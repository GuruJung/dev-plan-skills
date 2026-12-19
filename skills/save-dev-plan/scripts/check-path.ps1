# Read-only preflight for Windows PowerShell 5.1 and PowerShell 7.
param([string]$Root, [string]$Relative, [string]$Mode)
$ErrorActionPreference = 'Stop'
try {
    if ($args.Count -or $Mode -cnotin 'file','dir','new','probe-file','probe-dir') {
        throw 'Expected ROOT RELATIVE file|dir|new|probe-file|probe-dir'
    }
    $Root = $Root.Replace('/', '\')
    $Relative = $Relative.Replace('/', '\')
    if ($Root -notmatch '^(?:[a-z]:\\|\\\\[^\\?.]+[^\\]*\\[^\\]+\\)' -or
        !$Relative -or [IO.Path]::IsPathRooted($Relative)) {
        throw 'Expected absolute root and relative path'
    }
    # Drive roots include a separator. UNC share roots may not.
    $current = [IO.Path]::GetPathRoot($Root).TrimEnd('\') + '\'
    $parents = $Root.Substring($current.Length).Split('\')
    $parts = $parents + $Relative.Split('\')
    foreach ($part in $parts) {
        if (!$part -or $part.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
            $part -match '[. ]$|^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(\.|$)') {
            throw "Invalid path component: $part"
        }
    }

    # Check each parent before querying its child, including dangling junctions.
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $current = [IO.Path]::Combine($current, $parts[$i])
        try {
            $attributes = [IO.File]::GetAttributes($current)
        } catch [IO.FileNotFoundException], [IO.DirectoryNotFoundException] {
            if ($i -lt $parents.Count -or $Mode -in 'file','dir') { throw }
            'missing'
            exit 0
        }
        if ($attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Reparse point: $current" }
        $leaf = $i -eq $parts.Count - 1
        if ($leaf -and $Mode -eq 'new') { throw "Already exists: $current" }
        $directory = !$leaf -or $Mode -like '*dir'
        if ([bool]($attributes -band [IO.FileAttributes]::Directory) -ne $directory) {
            throw "Unexpected path type: $current"
        }
    }
    'present'
    exit 0
} catch {
    [Console]::Error.WriteLine("check-path: $_")
    exit 1
}
