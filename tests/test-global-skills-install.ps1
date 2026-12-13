# Exercise both PowerShell entry points in isolated homes, including rollback.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = Join-Path ([IO.Path]::GetTempPath()) ("dev plan " + [char]0xD55C + [guid]::NewGuid().ToString('N').Substring(0, 8))
$engine = (Get-Process -Id $PID).Path
$scripts = [IO.Path]::GetFullPath("$PSScriptRoot\..\scripts")
$vars = @('DEV_PLAN_WORKFLOW_TARGET_ROOT','DEV_PLAN_WORKFLOW_BACKUP_ROOT',
          'FEATURE_WORKFLOW_TARGET_ROOT','FEATURE_WORKFLOW_BACKUP_ROOT','CODEX_HOME','USERPROFILE','HOME')
$saved = @{}
foreach ($name in $vars) {
    $saved[$name] = [Environment]::GetEnvironmentVariable($name)
}

function Assert-Result($Condition, $Message) {
    if (-not $Condition) { throw $Message }
}

function Start-SkillProcess($Script, $Options = '') {
    $info = [Diagnostics.ProcessStartInfo]::new()
    $info.FileName = $engine
    $info.Arguments = "-NoProfile -NonInteractive -File ""$Script"" $Options"
    $info.UseShellExecute = $false
    $info.RedirectStandardError = $true
    $process = [Diagnostics.Process]::Start($info)
    return @{Process=$process; Log=$process.StandardError.ReadToEndAsync()}
}

function Wait-SkillProcess($Job, [bool]$Failure = $false) {
    if (-not $Job.Process.WaitForExit(90000)) {
        $Job.Process.Kill()
        throw "Timed out waiting for $($Job.Process.Id)"
    }
    $Job.Process.WaitForExit()
    $exitCode = $Job.Process.ExitCode
    Assert-Result ($null -ne $exitCode -and ($exitCode -ne 0) -eq $Failure) "Unexpected exit $exitCode. $($Job.Log.Result)"
}

function Test-Command($Mode, [switch]$Failure) {
    $file = if ($Mode -eq 'uninstall') { 'uninstall-global-skills.ps1' } else { 'install-global-skills.ps1' }
    $options = if ($Mode -eq 'check') { '-Check' } else { '' }
    Wait-SkillProcess (Start-SkillProcess "$scripts\$file" $options) $Failure.IsPresent
}

function Get-BackupSets {
    if ([IO.Directory]::Exists($backupDir)) {
        Get-ChildItem -LiteralPath $backupDir -Directory | Where-Object {
            [IO.File]::Exists("$($_.FullName)\.dev-plan-workflow-backup")
        } | Sort-Object Name
    }
}

try {
    [void][IO.Directory]::CreateDirectory($root)
    # PowerShell 7.5+ distinguishes an empty variable from a missing one.
    foreach ($name in $vars) { Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue }
    $env:USERPROFILE = "$root\home"
    $env:HOME = $env:USERPROFILE
    $env:CODEX_HOME = "$root\custom"
    [void][IO.Directory]::CreateDirectory($env:USERPROFILE)
    $default = "$root\home\.agents\skills"
    $env:FEATURE_WORKFLOW_TARGET_ROOT = "$root\retired"
    Test-Command install -Failure
    Assert-Result (-not [IO.Directory]::Exists($default)) 'Legacy variable triggered installation'
    Remove-Item -LiteralPath Env:FEATURE_WORKFLOW_TARGET_ROOT
    Test-Command install
    Test-Command check
    Assert-Result ([IO.File]::Exists("$default\implement-dev-plan\scripts\integrate-feature.ps1")) 'Missing default installation'
    $custom = "$root\custom\skills"
    [void][IO.Directory]::CreateDirectory("$custom\create-dev-plan")
    Test-Command install -Failure
    Test-Command uninstall -Failure
    [IO.Directory]::Move($default, "$root\previous")
    Test-Command install
    Test-Command check
    Assert-Result ([IO.File]::Exists("$custom\save-dev-plan\SKILL.md")) 'Partial CODEX_HOME installation not repaired'
    Assert-Result (-not [IO.Directory]::Exists($default)) 'Duplicate installation created'

    $stage = "$root\custom\.dev-plan-workflow-stage-interrupted"
    [void][IO.Directory]::CreateDirectory("$stage\old")
    [IO.File]::WriteAllText("$stage\.target", $custom)
    foreach ($skill in 'create-dev-plan','save-dev-plan','implement-dev-plan') {
        [IO.Directory]::Move("$custom\$skill","$stage\old\$skill")
    }
    Test-Command install -Failure
    Assert-Result (-not [IO.Directory]::Exists($default)) 'Ignored interrupted transaction'
    Assert-Result ([IO.File]::Exists("$stage\old\save-dev-plan\SKILL.md")) 'Lost recovery data'

    $dest = "$root\other\skills"
    $backupDir = "$root\other\backup"
    $env:DEV_PLAN_WORKFLOW_TARGET_ROOT = $dest
    $env:DEV_PLAN_WORKFLOW_BACKUP_ROOT = $backupDir
    [void][IO.Directory]::CreateDirectory("$dest\unmanaged")
    [IO.File]::WriteAllText("$dest\unmanaged\sentinel", 'user')
    Test-Command install
    Test-Command check
    Test-Command install
    Assert-Result (@(Get-BackupSets).Count -eq 0) 'Idempotent installation created a backup'
    $changed = "$dest\create-dev-plan\SKILL.md"
    [IO.File]::WriteAllText($changed, 'local')
    Test-Command check -Failure
    $jobs = foreach ($index in 1..8) { Start-SkillProcess "$scripts\install-global-skills.ps1" }
    foreach ($job in $jobs) { Wait-SkillProcess $job }
    Test-Command check
    $sets = @(Get-BackupSets)
    Assert-Result ($sets.Count -eq 1) 'Concurrent installs created duplicate backup sets'
    Assert-Result ([IO.File]::ReadAllText("$($sets[0].FullName)\create-dev-plan\SKILL.md") -eq 'local') 'Backup lost local changes'
    Assert-Result ([IO.File]::Exists("$($sets[0].FullName)\save-dev-plan\SKILL.md")) 'Partial backup'

    $outside = "$root\outside"
    [void][IO.Directory]::CreateDirectory($outside)
    [IO.File]::WriteAllText("$outside\sentinel", 'external')
    $junction = "$dest\create-dev-plan\junction"
    [void](New-Item -ItemType Junction -Path $junction -Target $outside)
    try {
        Test-Command install -Failure
        Test-Command uninstall -Failure
        Assert-Result ([IO.File]::Exists("$outside\sentinel")) 'Followed a junction'
    } finally { [IO.Directory]::Delete($junction) }

    # Fail the second promotion or removal, then compare all three previous copies.
    . "$scripts\global-skills-common.ps1"
    [IO.File]::WriteAllText($changed, 'must survive')
    Push-Location -LiteralPath $root
    try {
        Assert-Result ((Resolve-SkillRoot '.\other\skills') -eq $dest) 'Ignored PowerShell working directory'
    } finally { Pop-Location }
    $prior = Get-SkillManifest $dest
    foreach ($operation in 'install','uninstall') {
        & {
            function Move-SkillDirectory([string]$From, [string]$To) {
                if (($operation -eq 'install' -and $To -eq "$dest\save-dev-plan") -or
                    ($operation -eq 'uninstall' -and $From -eq "$dest\save-dev-plan")) {
                    throw 'injected failure'
                }
                [IO.Directory]::Move($From, $To)
            }
            $failed = $false
            try { Invoke-GlobalSkills $operation } catch {
                if ($_.Exception.Message -ne 'injected failure') { throw }
                $failed = $true
            }
            Assert-Result $failed 'Transaction did not encounter the injected failure'
            Assert-Result ((Get-SkillManifest $dest) -ceq $prior) 'Rollback did not restore all previous files'
        }
    }
    [void][IO.Directory]::CreateDirectory("$backupDir\20000101T000000Z-000001-install")
    & {
        function Remove-OldSkillBackups { throw 'injected cleanup failure' }
        $output = @(Invoke-GlobalSkills install 3>&1)
        Assert-Result ("$output".Contains('injected cleanup failure')) 'Missing cleanup warning'
        Assert-Result ("$output".Contains('installed:')) 'Cleanup failure obscured committed installation'
        Test-Command check
    }
    foreach ($index in 1..4) {
        [IO.File]::WriteAllText($changed, "stale $index")
        Invoke-GlobalSkills install
    }
    Test-Command uninstall
    Test-Command uninstall
    foreach ($skill in $skillNames) {
        Assert-Result (-not [IO.Directory]::Exists("$dest\$skill")) "Removal missed $skill"
    }
    Assert-Result ([IO.File]::Exists("$dest\unmanaged\sentinel")) 'Unmanaged skill was removed'
    Assert-Result (@(Get-BackupSets).Count -eq 5) 'Backup retention did not keep five sets'
    Assert-Result ([IO.Directory]::Exists("$backupDir\20000101T000000Z-000001-install")) 'Removed unrelated directory'
    Assert-Result (@(Get-BackupSets)[-1].Name.EndsWith('-uninstall')) 'Missing removal backup'
    Write-Output 'All Windows global installation tests passed.'
} finally {
    foreach ($name in $vars) {
        if ($null -eq $saved[$name]) { Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue }
        else { Set-Item -LiteralPath "Env:$name" -Value $saved[$name] }
    }
    if ([IO.Directory]::Exists($root)) { Remove-Item -LiteralPath $root -Recurse -Force }
}
