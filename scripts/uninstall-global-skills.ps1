# Back up and remove only the three managed skill directories.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
try {
    . "$PSScriptRoot\global-skills-common.ps1"
    Invoke-GlobalSkills uninstall
} catch {
    [Console]::Error.WriteLine("error: $_")
    exit 1
}
exit 0
