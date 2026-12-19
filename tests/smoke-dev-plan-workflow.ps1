# Verify promotion, integration and an isolated install/check/remove cycle.
$ErrorActionPreference = 'Stop'
$root = Join-Path ([IO.Path]::GetTempPath()) ('workflow smoke ' + [guid]::NewGuid().ToString('N'))
$target = $env:DEV_PLAN_WORKFLOW_TARGET_ROOT
$backup = $env:DEV_PLAN_WORKFLOW_BACKUP_ROOT
try {
    & "$PSScriptRoot/test-dev-plan-workflow.ps1" -SmokeOnly
    $env:DEV_PLAN_WORKFLOW_TARGET_ROOT = Join-Path $root 'skills'
    $env:DEV_PLAN_WORKFLOW_BACKUP_ROOT = Join-Path $root 'backups'
    $install = Join-Path $PSScriptRoot '../scripts/install-global-skills.ps1'
    & $install
    if ($LASTEXITCODE -ne 0) { throw 'Smoke install failed' }
    & $install -Check
    if ($LASTEXITCODE -ne 0) { throw 'Smoke verification failed' }
    $checker = Join-Path $env:DEV_PLAN_WORKFLOW_TARGET_ROOT 'save-dev-plan/scripts/check-path.ps1'
    & $checker $env:DEV_PLAN_WORKFLOW_TARGET_ROOT 'implement-dev-plan/scripts/promote-spec.ps1' file
    if ($LASTEXITCODE -ne 0) { throw 'Installed path checker failed' }
    & "$PSScriptRoot/../scripts/uninstall-global-skills.ps1"
    if ($LASTEXITCODE -ne 0) { throw 'Smoke uninstall failed' }
    foreach ($name in 'create-dev-plan', 'save-dev-plan', 'implement-dev-plan') {
        if (Test-Path -LiteralPath (Join-Path $env:DEV_PLAN_WORKFLOW_TARGET_ROOT $name)) {
            throw "Uninstall left $name installed"
        }
    }
    'Windows workflow smoke passed.'
} finally {
    $env:DEV_PLAN_WORKFLOW_TARGET_ROOT = $target
    $env:DEV_PLAN_WORKFLOW_BACKUP_ROOT = $backup
    if ([IO.Directory]::Exists($root)) { Remove-Item -LiteralPath $root -Recurse -Force }
}
