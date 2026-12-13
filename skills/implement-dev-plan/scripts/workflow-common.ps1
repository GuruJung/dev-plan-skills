# Shared by the standalone Windows promotion and integration helpers.
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$Utf8 = [Text.UTF8Encoding]::new($false, $true)
$GitExe = (Get-Command git.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source

function Get-FullPath([string] $Path) {
    if (-not $Path) { throw 'Missing path' }
    $native = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    $full = [IO.Path]::GetFullPath($native)
    if ($full -eq [IO.Path]::GetPathRoot($full)) { return $full }
    return $full.TrimEnd([char[]]'\/')
}

# Inspect ancestors before touching descendants. Test-Path alone can treat
# a dangling link or an inaccessible object as a free destination.
function Test-PlainPath([string] $Path, [switch] $Directory) {
    $full = Get-FullPath $Path
    $parent = [IO.Path]::GetDirectoryName($full)
    if ($parent -and !(Test-PlainPath $parent -Directory)) { return $false }
    try {
        $attributes = [IO.File]::GetAttributes($full)
    } catch [IO.FileNotFoundException] {
        return $false
    } catch [IO.DirectoryNotFoundException] {
        return $false
    }
    if (($attributes -band [IO.FileAttributes]::ReparsePoint) -or
        ([bool]($attributes -band [IO.FileAttributes]::Directory) -ne [bool]$Directory)) {
        throw "Unexpected path type or reparse point at $full"
    }
    return $true
}

# .NET Framework lacks ProcessStartInfo.ArgumentList. Use the Windows argv
# quoting rules, including doubled backslashes before quotes and at the end.
function ConvertTo-NativeArgument([string] $Value) {
    '"' + (($Value -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"'
}

function Invoke-WorkflowGit([string] $Root, [string[]] $Arguments, [int[]] $Allowed = @(0)) {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $GitExe
    $start.WorkingDirectory = $Root
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = $Utf8
    $start.Arguments = ($Arguments | ForEach-Object { ConvertTo-NativeArgument $_ }) -join ' '
    $process = [Diagnostics.Process]::Start($start)
    try {
        $errors = $process.StandardError.ReadToEndAsync()
        $output = $process.StandardOutput.ReadToEnd()
        $process.WaitForExit()
        if ($Allowed -notcontains $process.ExitCode) {
            throw "Git $($Arguments[0]) failed ($($process.ExitCode)) $($errors.Result)"
        }
        if ($process.ExitCode -eq 0) { return $output.TrimEnd([char[]]"`r`n") }
    } finally {
        $process.Dispose()
    }
}

function Get-WorktreeRoot([string] $Path) {
    if (!(Test-PlainPath $Path -Directory)) { throw "Missing worktree $Path" }
    $root = Invoke-WorkflowGit (Get-FullPath $Path) @('rev-parse','--path-format=absolute','--show-toplevel')
    if (!(Test-PlainPath $root -Directory)) { throw "Invalid Git worktree $Path" }
    return $root
}

function Get-WorkflowDirectory([string] $Root) {
    $common = Invoke-WorkflowGit $Root @('rev-parse','--path-format=absolute','--git-common-dir')
    Get-FullPath "$common/dev-plan-workflow"
}

function Get-WorkflowBranch([string] $Root) {
    Invoke-WorkflowGit $Root @('symbolic-ref','--quiet','--short','HEAD') @(0,1)
}

function Test-Dirty([string] $Root) {
    [bool](Invoke-WorkflowGit $Root @('status','--porcelain','--untracked-files=all'))
}
