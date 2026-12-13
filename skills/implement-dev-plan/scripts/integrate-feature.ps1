[CmdletBinding()]
param(
    [string] $MetadataDir, [string] $FeatureId,
    [string] $MainWorktree, [string] $FeatureWorktree,
    [string] $ExpectedMain, [string] $ExpectedFeature, [string] $FeatureTitle,
    [string] $MainBranch = 'main', [string] $RecoverPending,
    [string[]] $Smoke = @(), [switch] $SkipSmoke
)

function Stop-Integration([int] $Code, [string] $Message) {
    $states = @{20='stale-main'; 21='not-fast-forward'; 22='invalid-or-dirty-worktree';
                31='recovery-required'; 64='usage-error'}
    [Console]::Error.WriteLine("status=$($states[$Code]) $Message")
    exit $Code
}

function Open-WorkflowLock {
    while ($true) {
        $null = Test-PlainPath $lockPath
        try {
            return [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
        } catch [IO.IOException] {
            # Retry only ERROR_SHARING_VIOLATION.
            if (($_.Exception.GetBaseException().HResult -band 65535) -ne 32) { throw }
            Start-Sleep -Milliseconds 100
        }
    }
}

function Read-Marker([string] $Path) {
    if (!(Test-PlainPath $Path)) { return }
    try {
        $lines = [IO.File]::ReadAllLines($Path, $Utf8)
    } catch {
        Stop-Integration 31 "reason=unreadable-marker marker=$Path"
    }
    if ($lines.Length -eq 5) { $lines += 'required' }
    if ($lines.Length -ne 6 -or $lines[5] -cnotin @('required','skipped')) {
        Stop-Integration 31 "reason=invalid-marker marker=$Path"
    }
    if ($policy -and $policy -cne $lines[5]) {
        Stop-Integration 31 "reason=smoke-policy-mismatch marker=$Path"
    }
    return $lines
}

function Assert-Marker([string[]] $Lines, [string] $Kind) {
    if ($Lines[0] -cne $ExpectedMain -or $Lines[1] -cne $ExpectedFeature -or
        $Lines[2] -cnotmatch $hashPattern -or $Lines[3].Replace('\','/') -ne $mainRoot -or
        $Lines[4].Replace('\','/') -ne $featureRoot) {
        Stop-Integration 31 "reason=$Kind-marker-mismatch"
    }
}

function Write-Marker([string] $Path) {
    if (Test-PlainPath $Path) { Stop-Integration 31 "reason=marker-already-exists marker=$Path" }
    $temp = "$Path.tmp-$([guid]::NewGuid())"
    $fields = @($ExpectedMain,$ExpectedFeature,$merged,$mainRoot,$featureRoot,$policy)
    $stream = [IO.File]::Open($temp, 'CreateNew', 'Write', 'None')
    try {
        $bytes = $Utf8.GetBytes(($fields -join "`n") + "`n")
        $stream.Write($bytes, 0, $bytes.Length)
    } finally {
        $stream.Dispose()
    }
    [IO.File]::Move($temp, $Path)
}

function Assert-Worktrees {
    if ((Get-WorkflowBranch $mainRoot) -cne $MainBranch) {
        Stop-Integration 22 'reason=wrong-main-branch'
    }
    if ((Get-WorkflowDirectory $mainRoot) -ne $metadata -or
        (Get-WorkflowDirectory $featureRoot) -ne $metadata) {
        Stop-Integration 22 'reason=metadata-dir-mismatch'
    }
    if (!(Test-PlainPath $planDir -Directory)) {
        Stop-Integration 22 'reason=invalid-feature-metadata-dir'
    }
    $hasPending = Test-PlainPath $pendingPath
    $hasCompletion = Test-PlainPath $completionPath
    if (!(Test-PlainPath $planPath) -and !$hasCompletion) {
        Stop-Integration 64 'message=missing-local-plan'
    }
    if (!$hasPending) {
        if (Test-Dirty $mainRoot) { Stop-Integration 22 'reason=dirty-main' }
        if (Test-Dirty $featureRoot) { Stop-Integration 22 'reason=dirty-feature' }
    }
}

function Assert-SquashCommit {
    if ($merged -cnotmatch $hashPattern -or
        (Invoke-WorkflowGit $mainRoot @('rev-list','--parents','-n','1',$merged)) -cne "$merged $ExpectedMain" -or
        (Invoke-WorkflowGit $mainRoot @('rev-parse',"$merged^{tree}")) -cne $featureTree -or
        (Invoke-WorkflowGit $mainRoot @('log','-1','--format=%s',$merged)) -cne $subject) {
        Stop-Integration 31 'reason=invalid-squash-commit'
    }
}

function New-SquashCommit {
    $signing = Invoke-WorkflowGit $mainRoot @('config','--bool','--get','commit.gpgSign') @(0,1)
    $command = @('commit-tree',$featureTree,'-p',$ExpectedMain,'-m',$subject)
    if ($signing -eq 'true') { $command += '-S' }
    $commit = Invoke-WorkflowGit $mainRoot $command
    if ($signing -eq 'true') {
        $null = Invoke-WorkflowGit $mainRoot @('verify-commit',$commit)
    }
    return $commit
}

function Undo-Integration([string] $Reason) {
    if ((Get-WorkflowBranch $mainRoot) -cne $MainBranch) {
        Stop-Integration 31 'reason=wrong-main-branch'
    }
    $current = Invoke-WorkflowGit $mainRoot @('rev-parse','HEAD')
    if ($current -ceq $merged) {
        if ($Reason -eq 'recovery-requested' -and
            (Invoke-WorkflowGit $mainRoot @('rev-list','--parents','-n','1',$merged)) -cne "$merged $ExpectedMain") {
            Stop-Integration 31 'reason=invalid-squash-parent'
        }
        $null = Invoke-WorkflowGit $mainRoot @('reset','--hard',$ExpectedMain)
    } elseif ($Reason -ne 'recovery-requested' -or $current -cne $ExpectedMain) {
        Stop-Integration 31 'reason=main-moved-during-smoke'
    }
    if (Test-Dirty $mainRoot) { Stop-Integration 31 'reason=dirty-after-reset' }
    [IO.File]::Delete($pendingPath)
    "status=smoke-rolled-back pre=$ExpectedMain feature=$ExpectedFeature head=$merged failed_smoke=$Reason"
    exit 30
}

function Test-Smoke([string] $Command) {
    $exe = if ($PSVersionTable.PSEdition -eq 'Desktop') { 'powershell.exe' } else { 'pwsh.exe' }
    # A fresh child isolates exit, profiles, location changes and environment.
    $scriptText = @'
$ErrorActionPreference = 'Stop'
$global:LASTEXITCODE = 0
'@ + "`n" + $Command + "`n" + 'if (!$?) { exit 1 }; exit $LASTEXITCODE'
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($scriptText))
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = Join-Path $PSHOME $exe
    $start.WorkingDirectory = $mainRoot
    $start.UseShellExecute = $false
    $start.Arguments = "-NoLogo -NoProfile -NonInteractive -EncodedCommand $encoded"
    $child = [Diagnostics.Process]::Start($start)
    try {
        $child.WaitForExit()
        return ($child.ExitCode -eq 0)
    } finally {
        $child.Dispose()
    }
}

$lock = $null
$errorCode = 64
try {
    . "$PSScriptRoot/workflow-common.ps1"
    $hashPattern = '^(?:[0-9a-f]{40}|[0-9a-f]{64})\z'
    if (!$MetadataDir -or !$MainWorktree -or !$FeatureWorktree -or
        !$ExpectedMain -or !$ExpectedFeature -or !$FeatureTitle -or $FeatureTitle -match '[\r\n]' -or
        $FeatureId -cnotmatch '^[0-9]{8}-[a-z0-9][a-z0-9-]*\z' -or
        ($RecoverPending -and $RecoverPending -cnotin @('finish','smoke','rollback'))) {
        Stop-Integration 64 'message=invalid-arguments'
    }
    $policy = ''
    if ($SkipSmoke) { $policy = 'skipped' }
    if ($Smoke.Count -gt 0) {
        if ($SkipSmoke -or $Smoke -contains '') { Stop-Integration 64 'message=invalid-smoke' }
        $policy = 'required'
    }
    if ((!$policy -and $RecoverPending -ne 'rollback') -or
        ($RecoverPending -eq 'smoke' -and $policy -ne 'required')) {
        Stop-Integration 64 'message=invalid-smoke-policy'
    }
    $subject = "$FeatureTitle ($FeatureId)"
    $metadata = Get-FullPath $MetadataDir
    if (!(Test-PlainPath $metadata -Directory)) { Stop-Integration 64 'message=invalid-metadata-dir' }
    $planDir = "$metadata/plans/$FeatureId"
    $planPath = "$planDir/plan.md"
    $pendingPath = "$metadata/integration.pending"
    $completionPath = "$planDir/integration.complete"
    $lockPath = "$metadata/integration.lock"

    $errorCode = 22
    $mainRoot = Get-WorktreeRoot $MainWorktree
    $featureRoot = Get-WorktreeRoot $FeatureWorktree
    if ($featureRoot -eq $mainRoot) { Stop-Integration 22 'reason=same-worktree' }
    Assert-Worktrees
    # Reject invalid or downgraded markers before creating even a lock file.
    $null = Read-Marker $pendingPath
    $null = Read-Marker $completionPath
    $lock = Open-WorkflowLock
    Assert-Worktrees
    $errorCode = 31
    $pending = @(Read-Marker $pendingPath)
    $complete = @(Read-Marker $completionPath)
    $actualMain = Invoke-WorkflowGit $mainRoot @('rev-parse','HEAD')
    $actualFeature = Invoke-WorkflowGit $featureRoot @('rev-parse','HEAD')
    $done = $complete.Count -gt 0
    if ($pending.Count -or $done) {
        if ($pending.Count -and !$RecoverPending) {
            Stop-Integration 31 "reason=pending-integration marker=$pendingPath"
        }
        if ($done -and $RecoverPending -eq 'rollback') {
            Stop-Integration 64 'message=completed-integration-cannot-be-rolled-back'
        }
        if ($pending.Count) {
            Assert-Marker $pending 'pending'
            $merged = $pending[2]
        }
        if ($done) {
            Assert-Marker $complete 'completion'
            if ($actualMain -cne $complete[2] -or ($pending.Count -and $merged -cne $complete[2])) {
                Stop-Integration 31 'reason=completion-marker-mismatch'
            }
            $merged = $complete[2]
        }
        if ($ExpectedMain -cnotmatch $hashPattern -or $ExpectedFeature -cnotmatch $hashPattern -or
            $actualMain -cnotin @($merged,$ExpectedMain)) {
            Stop-Integration 31 'reason=pending-marker-mismatch'
        }
        if (Test-Dirty $mainRoot) { Stop-Integration 31 'reason=dirty-worktree-during-recovery' }
        # Before the fast-forward an unreferenced squash may already have been pruned.
        if ($RecoverPending -eq 'rollback') { Undo-Integration 'recovery-requested' }
        $featureTree = Invoke-WorkflowGit $mainRoot @('rev-parse',"$ExpectedFeature^{tree}")
        Assert-SquashCommit
        if ($actualFeature -cne $ExpectedFeature -or (Test-Dirty $featureRoot)) {
            Stop-Integration 31 'reason=changed-feature-during-recovery'
        }
    } else {
        if ($RecoverPending) { Stop-Integration 64 'message=no-pending-integration' }
        if ($actualFeature -cne $ExpectedFeature) { Stop-Integration 22 'reason=stale-feature' }
        if ($actualMain -cne $ExpectedMain) { Stop-Integration 20 "expected=$ExpectedMain actual=$actualMain" }
        $ancestor = Invoke-WorkflowGit $mainRoot @('merge-base','--is-ancestor',$actualMain,$actualFeature) @(0,1)
        if ($null -eq $ancestor) { Stop-Integration 21 "main=$actualMain feature=$actualFeature" }
        $featureTree = Invoke-WorkflowGit $mainRoot @('rev-parse',"$ExpectedFeature^{tree}")
        $merged = New-SquashCommit
        Assert-SquashCommit
        Write-Marker $pendingPath
    }

    if ($actualMain -ceq $ExpectedMain) {
        try {
            $null = Invoke-WorkflowGit $mainRoot @('merge','--ff-only',$merged)
        } catch {
            if (!$pending.Count -and (Invoke-WorkflowGit $mainRoot @('rev-parse','HEAD')) -ceq $ExpectedMain) {
                [IO.File]::Delete($pendingPath)
            }
            throw
        }
    }
    if (!$done) {
        for ($index = 0; $index -lt $Smoke.Count; $index++) {
            if (!(Test-Smoke $Smoke[$index])) { Undo-Integration $index }
        }
        if ((Get-WorkflowBranch $mainRoot) -cne $MainBranch -or
            (Invoke-WorkflowGit $mainRoot @('rev-parse','HEAD')) -cne $merged) {
            Stop-Integration 31 'reason=main-moved-during-smoke'
        }
        if (Test-Dirty $mainRoot) { Undo-Integration 'dirty-main-after-smoke' }
        if ((Invoke-WorkflowGit $featureRoot @('rev-parse','HEAD')) -cne $ExpectedFeature -or
            (Test-Dirty $featureRoot)) { Undo-Integration 'changed-feature-after-smoke' }
        Write-Marker $completionPath
    }
    if (Test-PlainPath $planPath) { [IO.File]::Delete($planPath) }
    if (Test-PlainPath $pendingPath) { [IO.File]::Delete($pendingPath) }
    $status = if ($SkipSmoke) { 'skipped' } else { 'passed' }
    $recovered = if ($done -and !$pending.Count) { ' recovered=true' } else { '' }
    "status=integrated pre=$ExpectedMain feature=$ExpectedFeature head=$merged smoke_count=$($Smoke.Count) smoke_status=$status$recovered marker=$completionPath"
    exit 0
} catch {
    Stop-Integration $errorCode "message=$_"
} finally {
    if ($null -ne $lock) { $lock.Dispose() }
}
