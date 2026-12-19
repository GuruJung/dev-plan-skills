# Dev Plan Skills

[Korean](README-ko.md)

Dev Plan Skills is a set of Codex skills for turning an agreed development plan into an
implemented, verified, independently reviewed, and integrated change. Git tracks the feature
spec, and local Git metadata holds a working copy of the implementation plan. The `@Plan`
brief can retain the full implementation plan after the local copy is removed.

The workflow provides three skills:

- `$create-dev-plan` interviews you and produces a decision-complete plan.
- `$save-dev-plan` saves a finalized plan without implementing it when called directly.
- `$implement-dev-plan` implements, verifies, reviews, and integrates a saved plan.

## Installation

You can ask Codex to "Install and verify the three dev-plan skills from this repository."
To install manually, choose the commands for your environment. All platforms require Git.

| Platform | Runtime |
|---|---|
| Linux | Bash with flock or Perl |
| macOS | System Bash 3.2 and Perl. No Homebrew required |
| Windows | Windows PowerShell 5.1 or PowerShell 7. No Git Bash or WSL required |

```bash
git clone https://github.com/GuruJung/dev-plan-skills.git
cd dev-plan-skills
scripts/install-global-skills.sh
scripts/install-global-skills.sh --check
```

```powershell
git clone https://github.com/GuruJung/dev-plan-skills.git
cd dev-plan-skills
.\scripts\install-global-skills.ps1
.\scripts\install-global-skills.ps1 -Check
```

The installer copies the English skills from `skills/` into independent directories.
Set `DEV_PLAN_WORKFLOW_TARGET_ROOT` to select a target. Otherwise it looks for existing
copies under `$CODEX_HOME/skills/`, `~/.codex/skills/` and `~/.agents/skills/`.
If several installations exist, specify the target. New installations default to `~/.agents/skills/`.
Rerun after updating or moving the repository. Start a new session if Codex does not detect the skills.

## Quick start

Enable OpenAI's official `@Plan` plugin in Codex. Describe the change with `$create-dev-plan`.
The `$` is part of the skill name. Enter these prompts in Codex.

```text
$create-dev-plan <describe the change>
```

If `@Plan` is active for this feature or you select it alongside `$create-dev-plan`, the skill
continues the same brief and interview. Otherwise, it automatically loads the instructions for
the enabled official `plan:plan` skill and applies them in this chat.
Loading the instructions may not open the plugin UI. If the official skill cannot
be verified or read, check the installation and retry with `@Plan` and `$create-dev-plan` together.

Review the summary and linked Page or Markdown brief. It contains both `Tracked Feature Spec`
and `Local Implementation Plan`. To proceed, choose implementation in `@Plan` or explicitly
ask to implement that plan. This saves the same conversation's
latest reviewed plan with `$save-dev-plan` and then continues with `$implement-dev-plan` using
the resolved feature ID without another confirmation. Implementation does not start when saving
fails or the saved artifacts do not match the plan.

Changes to the agreed scope require another review. Agreeing with a detail or marking the Page
`done` does not authorize implementation. Use `$save-dev-plan` directly to save only.

### Implementation requirements

Both direct invocation and automatic handoff require a separate implementer who does not
inherit the planning conversation. The main agent manages progress, Git operations, final
verification decisions and integration. The implementer reads the approved spec and local
plan, makes edits and verifies them. The default is one implementer. Only independent work
with disjoint edits can run in parallel. A separate reviewer examines the entire change.
Review fixes go to a new isolated implementer only if the original owner cannot be reused.

If no implementer is available or history isolation cannot be verified, the main agent stops
implementation without editing directly. It preserves existing changes and reports the cause
and preserved state. Resolve the issue, then resume with the same ID using
`$implement-dev-plan <feature-id>`. Completion reports and integration recovery without edits
require no implementer.

## Skill reference

| Skill | When to invoke it | Result |
|---|---|---|
| `$create-dev-plan` | Explicitly to plan a change with `@Plan` | Inspects the repository, resolves decisions with you, and separates a durable feature spec from a local implementation plan. It does not change the repository while planning. |
| `$save-dev-plan` | After final review to save only | Saves the latest finalized plan in common Git metadata and reports its feature ID. A direct invocation does not start implementation. |
| `$implement-dev-plan <feature-id>` | Explicitly to implement or resume | Uses an isolated feature worktree to promote the spec, implement the plan, run applicable verification and independent review, and integrate the verified tree into `main` as one squash commit. |

### Manual save and implementation

After final review, use the first prompt to save only. Use the second when ready to implement.
If automatic handoff stops, resolve the cause first. If saving already succeeded, use the
reported ID directly.

```text
$save-dev-plan
$implement-dev-plan <feature-id>
```

Use the `<feature-id>` reported by the first invocation in the second invocation. Use the same
`$implement-dev-plan <feature-id>` form to resume interrupted work. A successful implementation
does not automatically `push` or delete the feature branch or worktree.

Eval and post-integration smoke contracts are created independently, only when needed. The agent
assesses mandatory repository checks, actual change risk, and verification usefulness, then records
the reasons and suitable verification methods in the plan. Omitting contracts retains acceptance
criteria and independent review; failed checks or unavailable environments never count as success.
When smoke is unnecessary, integration and completion require no additional user confirmation.
Planning incorporates relevant project review rules, regressions, and edge cases; independent
review examines the entire change.

Both standard and goal-loop features scope verification by change impact. For a low-risk change,
evidence from previously verified completed artifacts may be reused without repeated confirmation
or content rereading when the applicable criteria remain valid and recorded paths, sizes, and
modification times match. Metadata equality is not proof of content identity; do not apply this
assumption to files still being written, missing records, unreliable modification times, or suspected
damage. Start with changed or missing files and dependent results; when acceptance criteria change,
reevaluate after assessing whether existing measurements suffice. Run independent checks in parallel
within approved CPU, memory, and I/O limits, recording why this is unsuitable when applicable.
Mandatory checks, explicit full-content inspection contracts, target and guardrail measurement, and
independent review of the entire change remain required.

Manage resources independently by host and type, and by device when individual GPU control is needed.
The default stop blocks new assignments to that resource and waits for running work to finish,
without automatically changing other resources' allocations or active states. Assess safe interruption
separately for immediate-release requests. If actual shared dependencies make an impact unavoidable,
disclose its scope and take only necessary actions.

## Workflow artifacts

The planning brief stays separate from Git history. A Page can retain the full implementation
plan after local cleanup. In a fresh clone, `$create-dev-plan` reads `docs/dev-plans/current-spec.md`
when present and follows relevant spec links for rationale. Earlier Pages are not required.
Cloning does not transfer pending plans or execution state.

Finalized plans are saved atomically under
`<git-common-dir>/dev-plan-workflow/plans/<id>/` as `spec.md`, `plan.md`, and `state.json`.
When implementation starts, only the durable feature spec is promoted to
`docs/dev-plans/specs/<id>/spec.md` and committed. The local implementation plan remains in Git
metadata for execution and recovery, then is deleted only after integration and applicable post-checks succeed and a completion marker records that success.

`docs/dev-plans/current-spec.md` normalizes current intent introduced or changed by the new
workflow. It is not a chronological archive or a merger of old specs. Source code and tests are
the source of truth for behavior, while current spec is authoritative for intent within its
declared coverage. A pure refactor that preserves current intent adds only its feature spec.
When current-spec meaning changes, align the prose language of the entire document with the
predominant prose language of the feature spec. Do not translate it for `No change`.

Before integration, reread latest main's current spec and compare it with this feature's approved
intent and the rebase result. Even when the feature diff is unchanged, changes to relevant intent,
constraints, or acceptance criteria require a new independent reviewer. Re-plan conflicting approved
intentions and scope fixes and revalidation by change impact.

## Updating, uninstalling, and restoring

### Update

Pull the desired repository revision and run the installer and its check again.

```bash
scripts/install-global-skills.sh
scripts/install-global-skills.sh --check
```

```powershell
.\scripts\install-global-skills.ps1
.\scripts\install-global-skills.ps1 -Check
```

### Uninstall

```bash
scripts/uninstall-global-skills.sh
```

```powershell
.\scripts\uninstall-global-skills.ps1
```

The uninstaller backs up and removes the three managed skills together. It succeeds without
changes when none of them is installed and leaves items with other names untouched.

### Restore a backup

Select a backup set from the `backup:` path reported during installation or removal.
Backups default to `skill-backups/dev-plan-workflow/` under the parent of the `target:` path.
Override this with `DEV_PLAN_WORKFLOW_BACKUP_ROOT`. A fresh installation with no previous
copies creates no backup.

For manual recovery, stop other installation and removal work and verify that all three managed
names are absent at the destination. Stop if there are links or junctions. Copy each available
managed skill directory from the selected backup to its original location. Use `cp -a` on Linux
and macOS or `Copy-Item -LiteralPath` with `-Recurse -Force` on Windows. Compare relative
paths, file contents and platform permissions against the backup.

Start a new Codex session if restored skills are not recognized. A later installation backs up
an older restored set again before replacing it with the current repository version.

## Maintainer guide

### Keep README translations synchronized

`README.md` is English and `README-ko.md` is Korean. They have the same meaning, strength,
structure, commands, paths, identifiers, and constraints. Neither language is a fixed editing
source.

After changing the intended source but before translating its counterpart, snapshot both Git
states and filesystem mtimes. A normal source candidate has exactly ` M`, `M `, or `MM` status.
When only one file is a candidate, use it as the source. When both are candidates, use the file
with the newer snapshotted mtime. Do not select a source for a clean pair. Stop and ask for an
explicit choice when mtimes are equal or either file has an `A`, `D`, `R`, `U`, untracked, or
other non-`M` change.

Keep that source selection fixed until synchronization finishes. Stop rather than overwrite an
unexpected later change. Translate the counterpart, compare the complete documents, and run:

```bash
tests/test-readme-sync.sh
```

The test checks structure, language boundaries, links, commands, and key contracts. It does not
replace the required semantic translation review.

### Edit and synchronize skill translations

`skills-ko/<skill>/SKILL.md` and `skills/<skill>/SKILL.md` are Korean and English counterparts
with the same meaning and strength. Neither language is a fixed editing source. Before changing
behavior in an existing tracked pair, snapshot its Git states and filesystem mtimes.

```bash
git status --short -- skills-ko/<skill>/SKILL.md skills/<skill>/SKILL.md
stat -c '%y %n' -- skills-ko/<skill>/SKILL.md skills/<skill>/SKILL.md
```

A normal source candidate has exactly ` M`, `M `, or `MM` status. If only one side is a candidate,
use it as the source. If both are candidates, use the newer snapshotted mtime. Do not synchronize
a clean pair. Stop for an explicit user choice when mtimes are equal or an `A`, `D`, `R`, `U`,
untracked, or other non-`M` change exists.

Keep the selected source fixed through the synchronization. Stop rather than overwrite unexpected
changes. When the selected source is Korean, translate its counterpart into English; when the
selected source is English, translate its counterpart into Korean with the same meaning and
strength. Preserve commands, paths, identifiers, enum values, and YAML or JSON keys.
Files installed from `skills/` must contain English ASCII text only; do not copy Korean counterparts
or development-only files there. `agents/openai.yaml` files and executable scripts have no Korean
counterparts and are maintained directly in English.

After comparing both documents, record and verify the synchronization state.

```bash
scripts/record-skill-sync.sh
scripts/check-skill-sync.sh
tests/test-skill-sync.sh
```

The recording command does not translate or select a source. It validates language boundaries
and paired changes, then atomically records current checksums. It refuses a one-sided change and
requires the tracked checksum state to match Git `HEAD`. Do not edit or delete
`skills-ko/.sync-state.sha256` directly. If the state is missing, modified, or damaged, restore it
from Git instead of re-baselining the current contents. Semantic equivalence is verified during
implementation review and independent review.

### Installation safety details

If one installed skill differs, the installer stages and verifies all three, backs up the complete
installed set, and replaces it transactionally. A failure restores the state from before the
installation. Installation and removal share one exclusive lock.

Only `create-dev-plan`, `save-dev-plan`, and `implement-dev-plan` are managed. Other names are
ignored. A symbolic link at a managed name causes a safe failure instead of being followed or
replaced. Only the five most recent workflow-wide backup sets are retained.

For isolated validation, set both `DEV_PLAN_WORKFLOW_TARGET_ROOT` and
`DEV_PLAN_WORKFLOW_BACKUP_ROOT`. The removed `FEATURE_WORKFLOW_*`,
`~/.agents/skill-backups/feature-workflow/`, and `.feature-workflow-*` namespaces are unsupported.
If an old environment variable is set, the scripts fail instead of silently falling back to the
default global paths.

### Improve the skills

Do not edit a globally installed copy when a problem is discovered in another project.

1. Preserve the consumer project's work at a safe checkpoint.
2. Prepare a report containing the skill name, this repository's Git commit, invocation, expected
   and actual behavior, minimal reproduction, relevant output and diff, and whether work is blocked.
3. Open a new Codex session in this repository and provide the report.
4. Plan and implement behavior changes with `$create-dev-plan`, `$save-dev-plan`, and
   `$implement-dev-plan`.
5. Validate candidate skills in the feature worktree with the minimal reproduction and an
   independent fresh session. Do not alter global installations for candidate testing.
6. Integrate the verified feature tree into `main` as one squash commit and rerun the failing step
   in the consumer project.

Keep the canonical working directory on a clean `main`. Make skill changes in feature worktrees and
use the Git commit hash as the installed version identifier. Start a new session or resume the
session if it does not recognize an integrated change.
