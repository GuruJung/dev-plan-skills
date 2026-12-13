# Install or verify the workflow. Use -Check to verify without replacing copies.
[CmdletBinding()]
param([switch]$Check)
$ErrorActionPreference = 'Stop'
try {
    . "$PSScriptRoot\global-skills-common.ps1"
    if ($Check) { Invoke-GlobalSkills check } else { Invoke-GlobalSkills install }
} catch {
    [Console]::Error.WriteLine("error: $_")
    exit 1
}
exit 0
