# Shared by the Windows PowerShell 5.1 and PowerShell 7 entry points.
Set-StrictMode -Version Latest
$skillNames = @('create-dev-plan', 'save-dev-plan', 'implement-dev-plan')
$sourceRoot = [IO.Path]::GetFullPath("$PSScriptRoot\..\skills")

function Get-PlainAttributes([string]$Path) {
    try { $attributes = [IO.File]::GetAttributes($Path) }
    catch [IO.FileNotFoundException] { return }
    catch [IO.DirectoryNotFoundException] { return }
    if ($attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "Refusing reparse point: $Path"
    }
    return $attributes
}

function Test-PlainDirectory([string]$Path) {
    $attributes = Get-PlainAttributes $Path
    if ($null -eq $attributes) { return $false }
    if (-not ($attributes -band [IO.FileAttributes]::Directory)) {
        throw "Expected directory: $Path"
    }
    return $true
}

function Assert-PlainParents([string]$Path) {
    $item = [IO.DirectoryInfo]::new($Path)
    if ($item.Parent) { Assert-PlainParents $item.Parent.FullName }
    [void](Test-PlainDirectory $item.FullName)
}

function Resolve-SkillRoot([string]$Path) {
    $native = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $dir = [IO.DirectoryInfo]::new($native)
    if (-not $dir.Parent) { throw "Invalid root: $Path" }
    return $dir.FullName.TrimEnd('\')
}

function Test-ManagedCopies([string]$Path) {
    foreach ($skill in $skillNames) {
        if (Test-PlainDirectory "$Path\$skill") { return $true }
    }
    return $false
}

function Assert-NoInterruptedTransaction([string]$Parent) {
    foreach ($stage in [IO.Directory]::GetDirectories($Parent, '.dev-plan-workflow-stage-*')) {
        if ((Test-PlainDirectory $stage) -and [IO.File]::Exists("$stage\.target")) {
            throw "Interrupted installation. Inspect recovery data and original target in $stage"
        }
    }
}

function Get-SkillTarget([switch]$Recheck) {
    if ($env:DEV_PLAN_WORKFLOW_TARGET_ROOT) {
        return Resolve-SkillRoot $env:DEV_PLAN_WORKFLOW_TARGET_ROOT
    }
    $profileRoot = $env:USERPROFILE
    if (-not $profileRoot) { $profileRoot = $HOME }
    $default = Resolve-SkillRoot "$profileRoot\.agents\skills"
    $candidates = @($default, "$profileRoot\.codex\skills")
    if ($env:CODEX_HOME) { $candidates += "$env:CODEX_HOME\skills" }
    $found = @()
    foreach ($candidate in $candidates) {
        $path = Resolve-SkillRoot $candidate
        if ($found -contains $path) { continue }
        Assert-PlainParents $path
        # Detection may race the short gap between removing old copies and
        # installing new ones. If nothing is visible, check again under the
        # corresponding lock before falling back to another location.
        $present = Test-ManagedCopies $path
        $parent = [IO.Path]::GetDirectoryName($path)
        if (-not $Recheck -and [IO.File]::Exists("$parent\.dev-plan-workflow.lock")) {
            $probe = Open-SkillLock $parent
            try {
                Assert-NoInterruptedTransaction $parent
                $present = Test-ManagedCopies $path
            } finally { $probe.Dispose() }
        }
        if ($present) { $found += $path }
    }
    if ($found.Count -gt 1) {
        throw "Multiple skill installations, specify DEV_PLAN_WORKFLOW_TARGET_ROOT: $($found -join ', ')"
    }
    if ($found.Count) { return $found[0] }
    return $default
}

function Open-SkillLock([string]$Parent) {
    $path = "$Parent\.dev-plan-workflow.lock"
    [void][IO.Directory]::CreateDirectory($Parent)
    while ($true) {
        [void](Get-PlainAttributes $path)
        try {
            return [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'None')
        } catch [IO.IOException] {
            if (($_.Exception.GetBaseException().HResult -band 65535) -notin 32,33) { throw }
            Start-Sleep -Milliseconds 100
        }
    }
}

# Enumerate one level at a time. Reject junctions before opening any child.
function Get-SkillTree([string]$Root, [string]$Subpath = '') {
    $directory = [IO.DirectoryInfo]::new("$Root\$Subpath")
    foreach ($entry in $directory.GetFileSystemInfos()) {
        $path = "$Subpath$($entry.Name)"
        $attributes = Get-PlainAttributes $entry.FullName
        if ($attributes -band [IO.FileAttributes]::Directory) {
            "D $path"
            Get-SkillTree $Root "$path\"
        } else {
            $hash = (Get-FileHash -LiteralPath $entry.FullName -Algorithm SHA256).Hash
            "F $hash $path"
        }
    }
}

function Get-SkillManifest([string]$Path) {
    if (-not (Test-PlainDirectory $Path)) { throw "Missing directory: $Path" }
    [string[]]$lines = @(Get-SkillTree $Path)
    [array]::Sort($lines, [StringComparer]::Ordinal)
    return ($lines -join [char]10)
}

function Copy-Skill([string]$Source, [string]$Destination) {
    [void][IO.Directory]::CreateDirectory($Destination)
    foreach ($entry in ([IO.DirectoryInfo]::new($Source)).GetFileSystemInfos()) {
        $path = "$Destination\$($entry.Name)"
        if ((Get-PlainAttributes $entry.FullName) -band [IO.FileAttributes]::Directory) {
            Copy-Skill $entry.FullName $path
        } else {
            [IO.File]::Copy($entry.FullName, $path)
        }
    }
}

function Copy-VerifiedSkill([string]$Source, [string]$Destination, [string]$Expected) {
    Copy-Skill $Source $Destination
    if ((Get-SkillManifest $Destination) -cne $Expected) {
        throw "Copy verification failed: $Destination"
    }
}

function Get-SourceManifests {
    Assert-PlainParents $sourceRoot
    $result = @{}
    foreach ($skill in $skillNames) {
        $dir = "$sourceRoot\$skill"
        $result[$skill] = Get-SkillManifest $dir
        $implicit = if ($skill -eq 'save-dev-plan') { 'true' } else { 'false' }
        $metadata = [IO.File]::ReadAllText("$dir\agents\openai.yaml")
        if (-not [IO.File]::Exists("$dir\SKILL.md") -or
            $metadata -cnotmatch "(?m)^\s*allow_implicit_invocation:\s*$implicit\s*$") {
            throw "Invalid skill source: $dir"
        }
    }
    $scripts = "$sourceRoot\implement-dev-plan\scripts"
    foreach ($name in "$sourceRoot\save-dev-plan\scripts\check-path.ps1",
                       "$scripts\promote-spec.ps1","$scripts\integrate-feature.ps1","$scripts\workflow-common.ps1") {
        if (![IO.File]::Exists($name)) { throw "Missing PowerShell helper: $name" }
        $tokens = $errors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($name, [ref]$tokens, [ref]$errors)
        if ($errors.Count) { throw "Invalid PowerShell helper $name - $($errors[0])" }
    }
    return $result
}

function New-SkillBackup($Kind, $Target, $Backup, $Existing) {
    [void][IO.Directory]::CreateDirectory($Backup)
    $stamp = [DateTime]::UtcNow.ToString("yyyyMMdd'T'HHmmss'Z'", [Globalization.CultureInfo]::InvariantCulture)
    $number = 0
    foreach ($name in [IO.Directory]::GetFileSystemEntries($Backup, "$stamp-*")) {
        if ([IO.Path]::GetFileName($name) -match "^$stamp-(\d{6})-") {
            $number = [Math]::Max($number, [int]$Matches[1] + 1)
        }
    }
    $dest = "$Backup\$stamp-$('{0:D6}' -f $number)-$Kind"
    $tmp = "$Backup\.tmp-$([guid]::NewGuid())"
    try {
        foreach ($skill in $Existing.Keys) {
            Copy-VerifiedSkill "$Target\$skill" "$tmp\$skill" $Existing[$skill]
        }
        $created = [DateTime]::UtcNow.ToString("yyyy-MM-dd'T'HH:mm:ss'Z'", [Globalization.CultureInfo]::InvariantCulture)
        $lines = @('schema_version=1', "kind=$Kind", "created_at=$created", "skills=$skillNames")
        [IO.File]::WriteAllText("$tmp\.dev-plan-workflow-backup", (($lines + '') -join [char]10))
        [IO.Directory]::Move($tmp, $dest)
    } finally {
        if ([IO.Directory]::Exists($tmp)) { Remove-Item -LiteralPath $tmp -Recurse -Force }
    }
    Write-Output "backup: $dest"
}

function Remove-OldSkillBackups([string]$Backup) {
    if (-not (Test-PlainDirectory $Backup)) { return }
    $sets = foreach ($dir in ([IO.DirectoryInfo]::new($Backup)).GetDirectories()) {
        if ($dir.Name -cnotmatch '^\d{8}T\d{6}Z-\d{6}-(install|uninstall)$') { continue }
        $kind = $Matches[1]
        if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
        $marker = "$($dir.FullName)\.dev-plan-workflow-backup"
        if (-not [IO.File]::Exists($marker)) { continue }
        if ([IO.File]::GetAttributes($marker) -band [IO.FileAttributes]::ReparsePoint) { continue }
        $lines = [IO.File]::ReadAllLines($marker)
        if ($lines -ccontains 'schema_version=1' -and $lines -ccontains "kind=$kind") { $dir.FullName }
    }
    foreach ($old in ($sets | Sort-Object -Descending | Select-Object -Skip 5)) {
        # Check for reparse points throughout the tree before recursive deletion.
        [void](Get-SkillManifest $old)
        Remove-Item -LiteralPath $old -Recurse -Force
    }
}

function Move-SkillDirectory([string]$From, [string]$To) {
    [IO.Directory]::Move($From, $To)
}

function Invoke-SkillTransaction($Mode, $Target, $Backup) {
    $existing = @{}
    $source = @{}
    if ($Mode -ne 'uninstall') { $source = Get-SourceManifests }
    $current = $true
    foreach ($skill in $skillNames) {
        if (Test-PlainDirectory "$Target\$skill") {
            $existing[$skill] = Get-SkillManifest "$Target\$skill"
        }
        if ($source[$skill] -cne $existing[$skill]) { $current = $false }
    }
    if ($Mode -eq 'check') {
        if (-not $current) { throw "Missing or stale skill copies at $Target" }
        return 'ok: all global skill copies are current'
    }
    if ($Mode -eq 'install' -and $current) { return 'unchanged: all global skill copies are current' }
    if ($Mode -eq 'uninstall' -and -not $existing.Count) { return 'unchanged: no global workflow skill copies are installed' }

    $stage = "$([IO.Path]::GetDirectoryName($Target))\.dev-plan-workflow-stage-$([guid]::NewGuid())"
    [void][IO.Directory]::CreateDirectory("$stage\old")
    $moved = @()
    $promoted = @()
    $keep = $true
    try {
        if ($Mode -eq 'install') {
            [void][IO.Directory]::CreateDirectory($Target)
            foreach ($skill in $skillNames) {
                Copy-VerifiedSkill "$sourceRoot\$skill" "$stage\$skill" $source[$skill]
            }
        }
        [IO.File]::WriteAllText("$stage\.target", $Target)
        if ($existing.Count) { New-SkillBackup $Mode $Target $Backup $existing }
        foreach ($skill in $skillNames) {
            if ($existing.ContainsKey($skill)) {
                Move-SkillDirectory "$Target\$skill" "$stage\old\$skill"
                $moved += $skill
            }
        }
        if ($Mode -eq 'install') {
            foreach ($skill in $skillNames) {
                Move-SkillDirectory "$stage\$skill" "$Target\$skill"
                $promoted += $skill
            }
        }
        $keep = $false
    } catch {
        $reason = $_
        $restoreFailed = $false
        foreach ($skill in $promoted) {
            try { [IO.Directory]::Move("$Target\$skill", "$stage\$skill") } catch { $restoreFailed = $true }
        }
        foreach ($skill in $moved) {
            try { [IO.Directory]::Move("$stage\old\$skill", "$Target\$skill") } catch { $restoreFailed = $true }
        }
        if ($restoreFailed) { throw "Incomplete rollback. Recovery files at $stage. $reason" }
        $keep = $false
        throw $reason
    } finally {
        if (-not $keep) {
            try { Remove-Item -LiteralPath $stage -Recurse -Force }
            catch { Write-Warning "Transaction cleanup failed at $stage. $_" }
        }
    }
    # Nothing below can undo a committed installation or removal.
    try { Remove-OldSkillBackups $Backup }
    catch { Write-Warning "Backup cleanup failed at $Backup. $_" }
    if ($Mode -eq 'install') { return 'installed: all global skill copies are current' }
    return 'removed: global workflow skill copies'
}

function Invoke-GlobalSkills([ValidateSet('install','check','uninstall')]$Mode) {
    if ($null -ne $env:FEATURE_WORKFLOW_TARGET_ROOT -or $null -ne $env:FEATURE_WORKFLOW_BACKUP_ROOT) {
        throw 'Use DEV_PLAN_WORKFLOW_* instead of FEATURE_WORKFLOW_*'
    }
    $target = Get-SkillTarget
    $parent = [IO.Path]::GetDirectoryName($target)
    $backup = Resolve-SkillRoot "$parent\skill-backups\dev-plan-workflow"
    if ($env:DEV_PLAN_WORKFLOW_BACKUP_ROOT) {
        $backup = Resolve-SkillRoot $env:DEV_PLAN_WORKFLOW_BACKUP_ROOT
    }
    if ("$backup\".StartsWith("$sourceRoot\", [StringComparison]::OrdinalIgnoreCase) -or
        "$sourceRoot\".StartsWith("$backup\", [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Backup path overlaps source tree'
    }
    foreach ($path in @($sourceRoot, $backup)) {
        if ("$target\".StartsWith("$path\", [StringComparison]::OrdinalIgnoreCase) -or
            "$path\".StartsWith("$target\", [StringComparison]::OrdinalIgnoreCase)) {
            throw "Overlapping skill paths: $target and $path"
        }
    }
    Assert-PlainParents $target
    Assert-PlainParents $backup
    $lock = Open-SkillLock $parent
    try {
        Assert-PlainParents $target
        Assert-PlainParents $backup
        Assert-NoInterruptedTransaction $parent
        if ($target -ne (Get-SkillTarget -Recheck)) { throw 'Installation location changed while waiting for lock' }
        Write-Output "target: $target"
        Invoke-SkillTransaction $Mode $target $backup
    } finally {
        $lock.Dispose()
    }
}
