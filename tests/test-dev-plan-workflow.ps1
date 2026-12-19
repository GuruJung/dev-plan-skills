# Run in Windows PowerShell 5.1 and PowerShell 7. No external test framework.
param([switch]$SmokeOnly)

$ErrorActionPreference = 'Stop'
$helpers = Join-Path $PSScriptRoot '../skills/implement-dev-plan/scripts'
$promote = Join-Path $helpers 'promote-spec.ps1'
$integrate = Join-Path $helpers 'integrate-feature.ps1'
$utf8 = [Text.UTF8Encoding]::new($false, $true)
# Keep source ASCII for Windows PowerShell's legacy script encoding.
$korean = [string][char]0xD55C + [char]0xAE00
$root = Join-Path ([IO.Path]::GetTempPath()) ("workflow $korean " + [guid]::NewGuid().ToString('N'))
$id = '20261213-example'
$title = "Example $korean feature"
$relative = "docs/dev-plans/specs/$id/spec.md"
$specText = "# $korean feature`n"
$check = 'if (!(Test-Path -LiteralPath feature.txt)) { exit 1 }'

function Assert-True([bool]$Condition, [string]$Message) {
    if (!$Condition) { throw "$caseName - $Message" }
}

function Invoke-GitTest([string]$Directory) {
    $result = & git.exe -C $Directory @args
    if ($LASTEXITCODE -ne 0) { throw "git $args failed in $Directory" }
    return $result
}

function New-Case([string]$Name, [switch]$Promotion) {
    $script:caseName = $Name
    $script:main = Join-Path $root $Name
    $script:feature = "$main-feature"
    $script:meta = Join-Path $main '.git/dev-plan-workflow'
    $script:planDir = Join-Path $meta "plans/$id"
    $script:plan = Join-Path $planDir 'plan.md'
    $script:spec = Join-Path $planDir 'spec.md'
    $script:tracked = Join-Path $feature $relative
    $script:pending = Join-Path $meta 'integration.pending'
    $script:complete = Join-Path $planDir 'integration.complete'
    $script:lock = Join-Path $meta 'integration.lock'
    [void][IO.Directory]::CreateDirectory($main)
    Invoke-GitTest $main init -q -b main
    Invoke-GitTest $main config user.name 'Workflow Test'
    Invoke-GitTest $main config user.email 'workflow@example.invalid'
    Invoke-GitTest $main config commit.gpgSign false
    Invoke-GitTest $main config core.autocrlf false
    Invoke-GitTest $main commit -q --allow-empty -m 'Initial commit'
    Invoke-GitTest $main worktree add -q -b "feature/$id" $feature
    $script:base = Invoke-GitTest $main rev-parse HEAD
    [void][IO.Directory]::CreateDirectory($planDir)
    [IO.File]::WriteAllText($plan, "Local plan`n", $utf8)
    if ($Promotion) {
        [IO.File]::WriteAllText($spec, $specText, $utf8)
        return
    }
    Add-Feature
}

function Add-Feature {
    [IO.File]::WriteAllText((Join-Path $feature 'feature.txt'), "Feature`n", $utf8)
    Invoke-GitTest $feature add feature.txt
    Invoke-GitTest $feature commit -q -m 'Implement feature'
    $script:head = Invoke-GitTest $feature rev-parse HEAD
    $script:integrationArgs = @{
        MetadataDir = $meta
        FeatureId = $id
        MainWorktree = $main
        FeatureWorktree = $feature
        ExpectedMain = $base
        ExpectedFeature = $head
        FeatureTitle = $title
        MainBranch = 'main'
    }
}

function Test-Promotion([bool]$Success) {
    & $promote -MetadataDir $meta -FeatureId $id -FeatureWorktree $feature
    Assert-True (($LASTEXITCODE -eq 0) -eq $Success) "unexpected promotion status $LASTEXITCODE"
    if (!$Success) {
        Assert-True ([IO.File]::ReadAllText($spec, $utf8) -ceq $specText) 'lost temporary spec'
        Assert-True ((Invoke-GitTest $feature rev-parse HEAD) -eq $base) 'unexpected promotion commit'
    }
}

function Test-Integration([int]$Expected, [hashtable]$Options, [string]$Contains) {
    $output = & $integrate @integrationArgs @Options
    $code = $LASTEXITCODE
    Assert-True ($code -eq $Expected) "expected status $Expected, got $code. Output was $output"
    if ($Contains) { Assert-True ("$output".Contains($Contains)) "expected $Contains in $output" }
}

function Assert-Unchanged {
    Assert-True ((Invoke-GitTest $main rev-parse HEAD) -eq $base) 'main changed'
    Assert-True ([IO.File]::Exists($plan)) 'local plan lost'
    Assert-True (!(Test-Path -LiteralPath $complete)) 'unexpected completion'
    Assert-True (!(Test-Path -LiteralPath $pending)) 'unexpected pending'
}

function Assert-Completed([string]$Policy) {
    $merged = Invoke-GitTest $main rev-parse HEAD
    Assert-True ($merged -ne $head) 'feature HEAD used instead of squash'
    Assert-True ((Invoke-GitTest $main rev-list --parents -n 1 HEAD) -eq "$merged $base") 'wrong parent'
    Assert-True ((Invoke-GitTest $main rev-parse 'HEAD^{tree}') -eq
        (Invoke-GitTest $feature rev-parse 'HEAD^{tree}')) 'wrong tree'
    Assert-True ((Invoke-GitTest $main log -1 '--format=%s') -ceq "$title ($id)") 'wrong subject'
    Assert-True ((Invoke-GitTest $feature rev-parse HEAD) -eq $head) 'feature moved'
    Assert-True (!(Test-Path -LiteralPath $plan)) 'plan survived completion'
    Assert-True (!(Test-Path -LiteralPath $pending)) 'pending survived completion'
    $lines = [IO.File]::ReadAllLines($complete, $utf8)
    Assert-True ($lines.Length -eq 6 -and $lines[0] -eq $base -and $lines[1] -eq $head -and
        $lines[2] -eq $merged -and $lines[5] -ceq $Policy) 'invalid completion marker'
}

function New-Pending([string]$Policy) {
    $tree = Invoke-GitTest $feature rev-parse 'HEAD^{tree}'
    $script:squash = Invoke-GitTest $main commit-tree $tree -p $base -m "$title ($id)"
    $mainPath = Invoke-GitTest $main rev-parse --show-toplevel
    $featurePath = Invoke-GitTest $feature rev-parse --show-toplevel
    $fields = @($base, $head, $squash, $mainPath, $featurePath)
    if ($Policy -ne 'legacy') { $fields += $Policy }
    # Exercise CRLF input without a trailing newline.
    [IO.File]::WriteAllText($pending, ($fields -join "`r`n"), $utf8)
}

function Disable-SigningKey {
    Invoke-GitTest $main config commit.gpgSign true
    Invoke-GitTest $main config gpg.format openpgp
    Invoke-GitTest $main config gpg.program 'missing-workflow-signing-command.exe'
}

function Test-Recovery {
    foreach ($policy in 'required', 'skipped', 'legacy') {
        foreach ($phase in 'before', 'advanced', 'completed', 'cleaned') {
            New-Case "$policy-$phase"
            New-Pending $policy
            $mode = 'required'
            $options = @{ Smoke = $check }
            $wrong = @{ SkipSmoke = $true }
            if ($policy -eq 'skipped') {
                $mode = 'skipped'
                $options = @{ SkipSmoke = $true }
                $wrong = @{ Smoke = $check }
            }
            if ($phase -ne 'before') { Invoke-GitTest $main merge -q --ff-only $squash }
            if ($phase -in 'completed', 'cleaned') {
                [IO.File]::Copy($pending, $complete)
                if ($phase -eq 'cleaned') { [IO.File]::Delete($plan) }
                if ($mode -eq 'required') { $options.Smoke = 'exit 1' }
            }
            $before = Invoke-GitTest $main rev-parse HEAD
            $marker = [IO.File]::ReadAllText($pending, $utf8)
            Test-Integration 31 ($wrong + @{ RecoverPending = 'finish' })
            Assert-True ((Invoke-GitTest $main rev-parse HEAD) -eq $before) 'policy mismatch changed HEAD'
            Assert-True ([IO.File]::ReadAllText($pending, $utf8) -ceq $marker) 'policy mismatch changed marker'
            Assert-True (!(Test-Path -LiteralPath $lock)) 'policy mismatch created lock'
            $recovery = 'finish'
            if ($phase -eq 'before' -and $policy -eq 'legacy') { $recovery = 'smoke' }
            Test-Integration 0 ($options + @{ RecoverPending = $recovery })
            Assert-True ((Invoke-GitTest $main rev-parse HEAD) -eq $squash) 'recovery used wrong squash'
            Assert-True (!(Test-Path -LiteralPath $pending) -and !(Test-Path -LiteralPath $plan)) 'cleanup failed'
            Test-Integration 31 $wrong
            Test-Integration 0 $options 'recovered=true'
        }
    }
    foreach ($phase in 'before', 'after', 'pruned') {
        New-Case "rollback-$phase"
        if ($phase -eq 'pruned') {
            New-Pending legacy
            Invoke-GitTest $main prune --expire now
            $null = & git.exe -C $main rev-parse --verify --quiet "$squash^{commit}"
            Assert-True ($LASTEXITCODE -ne 0) 'squash not pruned'
        } else { New-Pending skipped }
        if ($phase -eq 'after') { Invoke-GitTest $main merge -q --ff-only $squash }
        Test-Integration 30 @{ RecoverPending = 'rollback' }
        Assert-Unchanged
    }
    foreach ($markerPath in 'pending', 'complete') {
        New-Case "invalid-$markerPath"
        $file = if ($markerPath -eq 'pending') { $pending } else { $complete }
        foreach ($invalid in @("a`nb`nc`nd`n", "a`nb`nc`nd`ne`ninvalid`n")) {
            [IO.File]::WriteAllText($file, $invalid, $utf8)
            Test-Integration 31 @{ SkipSmoke = $true }
            Assert-True ([IO.File]::ReadAllText($file, $utf8) -ceq $invalid) 'invalid marker changed'
            Assert-True (!(Test-Path -LiteralPath $lock)) 'invalid marker created lock'
            Assert-True ((Invoke-GitTest $main rev-parse HEAD) -eq $base) 'invalid marker moved main'
        }
    }
}

function Test-LockRecovery {
    New-Case 'lock'
    $exe = (Get-Process -Id $PID).Path
    $ready = Join-Path $root 'ready'
    $holder = $null
    $waiter = $null
    # Hold a real exclusive handle in a separate process and kill it during
    # contention. The waiter must recheck the worktree before proceeding.
    $hold = @'
$ErrorActionPreference = 'Stop'
$handle = [IO.File]::Open($lock, 'OpenOrCreate', 'ReadWrite', 'None')
[IO.File]::WriteAllText($ready, 'ready')
Start-Sleep -Seconds 45
'@
    $hold = "`$lock = '$($lock.Replace("'", "''"))'`n`$ready = '$($ready.Replace("'", "''"))'`n" + $hold
    $opts = ($integrationArgs | ConvertTo-Json -Compress).Replace("'", "''")
    $wait = @"
`$ErrorActionPreference = 'Stop'
`$params = @{}
(ConvertFrom-Json '$opts').PSObject.Properties | ForEach-Object { `$params[`$_.Name] = `$_.Value }
& '$($integrate.Replace("'", "''"))' @params -SkipSmoke
exit `$LASTEXITCODE
"@
    try {
        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($hold))
        $holder = Start-Process $exe -ArgumentList '-NoProfile','-NonInteractive','-EncodedCommand',$encoded -NoNewWindow -PassThru
        $limit = [DateTime]::UtcNow.AddSeconds(15)
        while (![IO.File]::Exists($ready)) {
            if ($holder.HasExited -or [DateTime]::UtcNow -gt $limit) { throw 'lock holder failed' }
            Start-Sleep -Milliseconds 50
        }
        $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($wait))
        $waiter = Start-Process $exe -ArgumentList '-NoProfile','-NonInteractive','-EncodedCommand',$encoded -NoNewWindow -PassThru
        $null = $waiter.Handle
        Assert-True (!$waiter.WaitForExit(2500)) 'second integration failed to wait'
        Assert-Unchanged
        $dirty = Join-Path $main 'late-change.txt'
        [IO.File]::WriteAllText($dirty, 'keep me', $utf8)
        $holder.Kill()
        $holder.WaitForExit()
        Assert-True ($waiter.WaitForExit(20000) -and $waiter.ExitCode -eq 22) 'waiter ignored concurrent change'
        Assert-Unchanged
        Assert-True ([IO.File]::ReadAllText($dirty) -ceq 'keep me') 'concurrent change lost'
        [IO.File]::Delete($dirty)
        Test-Integration 0 @{ SkipSmoke = $true }
        Assert-Completed skipped
    } finally {
        foreach ($child in $holder, $waiter) {
            if ($child) {
                if (!$child.HasExited) { $child.Kill(); $child.WaitForExit() }
                $child.Dispose()
            }
        }
    }
}

$previousEncoding = [Console]::OutputEncoding
try {
    [Console]::OutputEncoding = $utf8
    New-Case 'promotion' -Promotion
    Test-Promotion $true
    Assert-True (!(Test-Path -LiteralPath $spec)) 'temporary spec not removed'
    Assert-True ([IO.File]::ReadAllText($plan, $utf8) -ceq "Local plan`n") 'local plan changed'
    Assert-True ([IO.File]::ReadAllText($tracked, $utf8) -ceq $specText) 'spec changed'
    $paths = @(Invoke-GitTest $feature diff-tree --no-commit-id --name-only -r HEAD)
    Assert-True ($paths.Count -eq 1 -and $paths[0] -ceq $relative) 'expected only the tracked spec'
    Assert-True ((Invoke-GitTest $feature log -1 '--format=%s') -ceq "docs(spec): add $id") 'wrong subject'
    $first = Invoke-GitTest $feature rev-parse HEAD
    Test-Promotion $true
    Assert-True ((Invoke-GitTest $feature rev-parse HEAD) -eq $first) 'promotion was not idempotent'
    Add-Feature
    Test-Integration 0 @{ Smoke = $check } 'smoke_status=passed'
    Assert-Completed required
    if ($SmokeOnly) { return }
    Test-Integration 0 @{ Smoke = 'exit 1' } 'recovered=true'

    foreach ($failure in 'missing-plan', 'staged', 'conflict', 'signing') {
        New-Case "promote-$failure" -Promotion
        switch ($failure) {
            'missing-plan' { [IO.File]::Delete($plan) }
            'staged' {
                [IO.File]::WriteAllText((Join-Path $feature 'other.txt'), 'keep me', $utf8)
                Invoke-GitTest $feature add other.txt
            }
            'conflict' {
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($tracked))
                [IO.File]::WriteAllText($tracked, 'preserve', $utf8)
            }
            'signing' { Disable-SigningKey }
        }
        Test-Promotion $false
        if ($failure -eq 'staged') {
            Assert-True ((Invoke-GitTest $feature diff --cached --name-only) -eq 'other.txt') 'index changed'
        }
        if ($failure -eq 'conflict') {
            Assert-True ([IO.File]::ReadAllText($tracked) -ceq 'preserve') 'conflicting spec overwritten'
        }
    }

    $checker = Join-Path $PSScriptRoot '../skills/save-dev-plan/scripts/check-path.ps1'
    function Test-Checker($RelativePath, $Mode, $Expected) {
        $result = & $checker $meta $RelativePath $Mode
        if ($Expected -eq 'reject') {
            Assert-True ($LASTEXITCODE -ne 0) "accepted $RelativePath as $Mode"
        } else {
            Assert-True ($LASTEXITCODE -eq 0 -and $result -eq $Expected) "unexpected result for $RelativePath"
        }
    }
    New-Case 'junction' -Promotion
    # Reach the invalid leaf without touching the network or losing empty components.
    $originalError = [Console]::Error
    try {
        foreach ($unc in '\\localhost\share\repo', '\\localhost\share\\repo') {
            $captured = [IO.StringWriter]::new()
            [Console]::SetError($captured)
            & $checker $unc 'plans/..' new
            $expected = if ($unc.Contains('share\\')) { '' } else { '..' }
            Assert-True ($LASTEXITCODE -ne 0 -and
                $captured.ToString().Trim() -eq "check-path: Invalid path component: $expected".Trim()) 'UNC root split'
        }
    } finally {
        [Console]::SetError($originalError)
    }
    Test-Checker "plans/$id/plan.md" file present
    Test-Checker "plans/$id" dir present
    Test-Checker 'plans/new/state.json' new missing
    Test-Checker 'plans/new' probe-dir missing
    Test-Checker "plans/$id" probe-file reject
    Test-Checker "plans/$id" new reject
    Test-Checker 'plans/new/state.json' file reject
    Test-Checker 'absent/../../outside' new reject
    Test-Checker 'plans/.. /outside' new reject
    Test-Checker 'plans/file:stream' new reject
    Test-Checker $main dir reject
    Assert-True (![IO.Directory]::Exists("$meta/plans/new")) 'preflight created a directory'
    $outside = Join-Path $root 'outside'
    [IO.Directory]::Move($planDir, $outside)
    $null = New-Item -ItemType Junction -Path $planDir -Target $outside
    try {
        Test-Checker "plans/$id" dir reject
        Test-Checker "plans/$id/plan.md" file reject
        Test-Checker "plans/$id/integration.complete" probe-file reject
        Test-Checker "plans/$id/state.json" new reject
        Assert-True ([IO.File]::Exists("$outside/plan.md")) 'changed junction target'
        Test-Promotion $false
        Add-Feature
        Test-Integration 22 @{ SkipSmoke = $true }
        Assert-Unchanged
    } finally {
        [IO.Directory]::Delete($planDir)
    }

    New-Case 'skip'
    Test-Integration 64 @{}
    Test-Integration 64 @{ Smoke = $check; SkipSmoke = $true }
    Test-Integration 64 @{ RecoverPending = 'smoke'; SkipSmoke = $true }
    Assert-Unchanged
    Test-Integration 0 @{ SkipSmoke = $true } 'smoke_count=0 smoke_status=skipped'
    Assert-Completed skipped
    Test-Integration 31 @{ Smoke = $check }
    Test-Integration 0 @{ SkipSmoke = $true } 'recovered=true'

    New-Case 'smoke-failure'
    Test-Integration 30 @{ Smoke = @($check, 'exit 1') }
    Assert-Unchanged

    New-Case 'concurrent-feature-change'
    $move = "git.exe -C '$($feature.Replace("'", "''"))' commit --allow-empty -q -m concurrent"
    Test-Integration 30 @{ Smoke = $move }
    Assert-Unchanged
    Assert-True ((Invoke-GitTest $feature rev-parse HEAD) -ne $head) 'feature change discarded'

    foreach ($failure in 'dirty-main', 'dirty-feature', 'stale-main', 'stale-feature', 'signing') {
        New-Case $failure
        $status = 22
        switch ($failure) {
            'dirty-main' { [IO.File]::WriteAllText((Join-Path $main 'new.txt'), 'dirty') }
            'dirty-feature' { [IO.File]::WriteAllText((Join-Path $feature 'feature.txt'), 'dirty') }
            'stale-main' {
                Invoke-GitTest $main commit -q --allow-empty -m newer
                $status = 20
                $base = Invoke-GitTest $main rev-parse HEAD
            }
            'stale-feature' { Invoke-GitTest $feature commit -q --allow-empty -m newer }
            'signing' { Disable-SigningKey; $status = 31 }
        }
        $before = Invoke-GitTest $feature rev-parse HEAD
        Test-Integration $status @{ SkipSmoke = $true }
        Assert-Unchanged
        Assert-True ((Invoke-GitTest $feature rev-parse HEAD) -eq $before) 'failed integration moved feature'
    }
    Test-Recovery
    Test-LockRecovery
    'All Windows workflow tests passed.'
} finally {
    [Console]::OutputEncoding = $previousEncoding
    if ([IO.Directory]::Exists($root)) { Remove-Item -LiteralPath $root -Recurse -Force }
}
