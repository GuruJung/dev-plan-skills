[CmdletBinding()]
param([string] $MetadataDir, [string] $FeatureWorktree, [string] $FeatureId)

function Assert-OnlySpecChanges {
    $changes = Invoke-WorkflowGit $root @('status','--porcelain','--untracked-files=all')
    if ($changes -and ($changes.Length -lt 4 -or $changes.Substring(3) -cne $relative)) {
        throw "Feature worktree contains an unrelated change $changes"
    }
}

try {
    . "$PSScriptRoot/workflow-common.ps1"
    if ($FeatureId -cnotmatch '^[0-9]{8}-[a-z0-9][a-z0-9-]*\z') { throw 'Invalid feature ID' }
    $root = Get-WorktreeRoot $FeatureWorktree
    if ((Get-WorkflowBranch $root) -cne "feature/$FeatureId") { throw 'Unexpected feature branch' }
    $metadata = Get-WorkflowDirectory $root
    if ((Get-FullPath $MetadataDir) -ne $metadata) { throw 'Metadata directory mismatch' }

    $planDir = "$metadata/plans/$FeatureId"
    $source = "$planDir/spec.md"
    $relative = "docs/dev-plans/specs/$FeatureId/spec.md"
    $target = "$root/$relative"
    if (!(Test-PlainPath "$planDir/plan.md")) { throw 'Missing local plan' }
    $present = Test-PlainPath $target
    $promoting = Test-PlainPath $source
    if ($promoting) {
        Assert-OnlySpecChanges
        if (!$present) {
            $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
            $temp = "$target.tmp-$([guid]::NewGuid())"
            [IO.File]::Copy($source, $temp)
            try {
                if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $temp).Hash) {
                    throw 'Copied spec failed verification'
                }
                [IO.File]::Move($temp, $target)
            } finally {
                if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
            }
        }
        if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
            throw 'Temporary and tracked specs differ'
        }
        Assert-OnlySpecChanges
        $null = Invoke-WorkflowGit $root @('add','--',$relative)
        $staged = Invoke-WorkflowGit $root @('diff','--cached','--name-only')
        if ($staged) {
            if ($staged -cne $relative) { throw 'Index contains unrelated changes' }
            $null = Invoke-WorkflowGit $root @('commit','-m',"docs(spec): add $FeatureId",'--',$relative)
        }
    } elseif (!$present) { throw 'Missing tracked spec' }

    $committed = Invoke-WorkflowGit $root @('rev-parse','--verify',"HEAD:$relative")
    if (Test-Dirty $root) { throw 'Feature worktree is not clean' }
    if ($promoting) {
        # Use the target's line-ending policy when comparing to the Git object.
        $expected = Invoke-WorkflowGit $root @('hash-object',"--path=$relative",'--',$source)
        if ($committed -cne $expected) { throw 'Committed spec differs from temporary spec' }
        [IO.File]::Delete($source)
    }
    $head = Invoke-WorkflowGit $root @('rev-parse','HEAD')
    "spec_path=$relative commit=$head"
    exit 0
} catch {
    [Console]::Error.WriteLine("error: $_")
    exit 1
}
