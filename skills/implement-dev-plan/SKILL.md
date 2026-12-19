---
name: implement-dev-plan
description: Implement or resume a saved feature on explicit "$implement-dev-plan [<id>]" requests or immediately after an approved save-dev-plan handoff.
---

# Implement Dev Plan

Use the user's language unless asked otherwise. Preserve commands, paths, identifiers, enums and keys.

## Entry

Run only on explicit invocation or a single immediate `$save-dev-plan` handoff after successful save or verified reuse. Handoff requires the unchanged latest reviewed plan, resolved ID, metadata below and the user's `@Plan` implementation choice or explicit request to implement it in this conversation. Reject drafts, reopened decisions, save-only requests and repeat dispatch. Comments, `done` and metadata alone grant no authority.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

Run this skill's `.sh` helpers with Bash on Linux/macOS and `.ps1` with PowerShell on Windows. Check every exit code.

Before accessing workflow metadata or tracked specs use `../save-dev-plan/scripts/check-path.sh ROOT RELATIVE MODE` or `../save-dev-plan/scripts/check-path.ps1 ROOT RELATIVE MODE`. Use a physical absolute Git common directory or registered worktree and a contract-relative path. Use `file` or `dir` for existing paths, `new` for creation and `probe-file` or `probe-dir` for optional paths (`present` or `missing`). Validate IDs against `^[0-9]{8}-[a-z0-9][a-z0-9-]*$` before constructing paths. Check before listing or reading candidates, plans, specs, state, evidence and recovery markers. Stop on failure.

Resolve `<git-common-dir>/dev-plan-workflow/plans/<id>/` by explicit or delegated ID, latest feature here, current registered worktree, then sole nonterminal feature. Ask if ambiguous. Stop on unknown IDs or invalid artifacts.

Require matching `state.json` (schema_version 2, `standard` or `goal-loop`), temporary `spec.md` or committed `spec_path`, and `plan.md` with matching boolean `eval_required` and `smoke_required`. Only terminal state or valid `integration.complete` permits a missing plan. Check recovery smoke policy against state. Never infer missing content or search alternate paths.

## Roles and assignment

Apply these rules to direct invocation and automatic handoff for both `standard` and `goal-loop`.

- Only the main agent manages approved scope, worktree preparation, atomic shared state updates, Git operations that change state (staging, commits, branches, rebase), checkpoints, goals and budgets, final verification decisions, review coordination, integration and user reporting. Delegate independent exploration, analysis or verification as useful.
- Assign all content edits to code, tests, docs and the current spec exclusively to isolated implementers. This includes resumption, failed checks, review fixes and updates for latest `main`. Never edit directly as the main agent. Do not create an implementer for steps without edits such as reporting completion or recovering integration.
- Default to one implementer. The main agent may add implementers only for independent work with disjoint edits in the same feature worktree and approved scope. Assign each shared file to one owner. If only parallelism is unavailable, proceed sequentially with one implementer.

Start every implementer without inheriting planning history using `fork_turns="none"` or equivalent. Never forward a copy or summary of the conversation. Send only the feature ID, verified paths for the spec, plan and current spec, worktree, branch and base revision, current work status, assignment, constraints and verification details. Instruct implementers as follows.

1. Do not invoke this skill again or delegate further. Do not change Git or shared execution state. Follow repository instructions and the path checks above. Read the approved spec and local plan, plus the current spec if present. Check the branch before writes. Implement and verify within the assigned worktree and scope. Stop and notify the main agent of material gaps, ambiguity, conflicts, unsafe decisions or blockers.
2. Stop editing and report changed files, checks run and results, unresolved issues and confirmation that edits have stopped. Stand by without editing during review.

As the main agent, ask the user about unclear intent, unsafe decisions and blockers. Replan as needed. Collect all delegated results, compare with actual changes including untracked files and confirm edits have stopped before reassignment, staging, commits, checkpoint creation or restoration, rebase, final verification, review or integration. Apply this on interruption and resumption too.

Stop implementation if no implementer is available, history isolation cannot be verified or you cannot confirm prior results and the end of editing. Preserve existing changes. Report the cause, preserved state and how to resume with `$implement-dev-plan <id>` using the same ID after resolving the issue.

## Prepare or resume

Block other integrations on `integration.pending`. For its feature require a user choice to finish or roll back. Recover a completion marker first. For completed work report status and stop.

For `planned`:

1. Find the unique clean, committed `main` worktree including untracked files. Exclude `/.worktrees/` once in Git common `info/exclude`. Fetch `origin/main` when configured, fast-forward if behind, stop on divergence.
2. Use `feature/<id>` and `<main-worktree>/.worktrees/<id>`. Create with `git worktree add -b` from main if both absent. Reuse only a matching pair. Stop on conflicts.
3. Promote the spec with the bundled helper. On re-entry require the tracked spec at HEAD if the temporary copy is gone. With both present use the helper to verify equality and finish promotion. Stop on mismatch.

```text
scripts/promote-spec.sh \
  --metadata-dir <git-common-dir>/dev-plan-workflow \
  --feature-worktree <feature-path> \
  --feature-id <id>
```

```powershell
& "$SkillDir/scripts/promote-spec.ps1" -MetadataDir $MetadataDir -FeatureWorktree $FeatureWorktree -FeatureId $FeatureId
```

After successful promotion of a planned feature, atomically record `prepared`, canonical worktree, branch, spec commit as checkpoint and timestamp. Continue from that commit. Use only this feature worktree for feature work, checking the branch before writes.

On interrupted work compare plan, specs and state with Git worktrees, branch, HEAD, merge-base, changes (including untracked), commits, goal, validation, review and integration evidence. Revalidate main below. Git is authoritative. Show discrepancies and obtain a recovery choice before repairs. Never discard user work or reset, move or remove existing feature work without explicit approval.

## Implement

As the implementer, follow tracked intent and the local plan. Apply `Current Spec Impact` to `docs/dev-plans/current-spec.md`. For `No change` leave it untouched even across languages. For `add`, `replace` or `remove`, preserve coverage, retained intent and rationale, linking relevant specs. Keep only current decisions. If missing, limit coverage to decisions under this system including this feature. Match all prose to the tracked spec's predominant language. Ignore and preserve frontmatter, code, commands, paths, identifiers, enums and keys. Notify the main agent if unclear.

### Goal-loop only

As the main agent, read the `Goal Contract` before code changes. Query the native goal and adopt only the matching ID and objective. Create if absent. Ask before pausing, clearing or replacing an unrelated unfinished goal. Without goal tools print the exact `/goal <objective>` and wait for startup.

Use approved limits only, including tokens. From a clean baseline, serialize experiments that edit the worktree. Log parameters, metrics, guardrails, time, budget and HEAD each run. Commit only valid improvements per tie rules. Restore failed or worse agent-owned changes to the best checkpoint without overlapping trials. Stop on unexpected changes. Replan on exhaustion. Complete only after verifying target and guardrails, report native token usage if budgeted, then verify and review the best checkpoint.

## Verify

Bind evidence to a clean feature HEAD with logical commits and the examined main SHA. Return to implementation for failed checks or other necessary fixes. After any change, reassess risk and refresh affected verification and review. Keep mandatory checks, agreed full inspections, target and guardrail measurements and whole-change review. Agree on contract changes explicitly. Failed or unavailable checks never count as success.

- `eval_required: true`: run the full contract and record commands, results, durations, HEAD and timestamps in `eval-results.json`. Otherwise record actual verification and omission reasons.
- For accumulated results, separate file stability from validity under changes to generation, criteria, inputs and environment. Reevaluate sufficient measurements. Check applicability to earlier outputs. Start with changed, missing or suspect files and dependents. Justify wider inspection. Resource changes or missing records alone do not require a full rescan.
- On low-risk changes reuse verified, complete, still-valid evidence without reconfirmation if recorded paths, sizes and reliable mtimes match and no damage is suspected. This does not prove identical content. Record criteria, provenance, scope and rationale for reuse and resumption separately from fresh runs. Never relabel old results or approvals for a new HEAD.
- Parallelize independent checks within CPU, memory and I/O limits or record why not. Manage allocation, stop and resume independently by host, type and device as needed, including verification. Stop new assignments and drain active work by default. For immediate release assess safe interruption, checkpointing and reassignment. Disclose unavoidable shared effects and limit changes accordingly.

## Independent review

After verification, use one fresh reviewer subagent uninvolved in implementation. Stop before integration if unavailable. Supply only the tracked spec and acceptance criteria, main and final current specs distinguished by SHA, comparison ref, feature HEAD, full merge diff target and actual verification evidence including eval results or omission reasons. Give these instructions:

- Read only. Do not edit, commit, push, post comments or delegate. Read applicable `AGENTS.md`, overrides, review guides, specs and evidence. Inspect the entire merge-base to HEAD diff, surrounding code for every changed path, tests and callers. Continue after findings.
- Compare against latest main intent and `Current Spec Impact` for conflicts and omissions. Check evidence validity, reuse, scope and parallelism. Look beyond the checklist.
- Report actionable, meaningful defects introduced here with real scenarios, excluding speculation, pre-existing issues, intentional changes and nits. Order by severity using `[P1] Imperative title - path:line`. Cite minimal overlapping diff lines and original rule locations if applicable. Give overall assessment, gaps, risks and explicit acceptance.

Fix all P0-P2. As the main agent, first assign each fix to its original implementer with the latest baseline, finding and verification requirements. Assign a new implementer under the same isolation rules only if that owner cannot be reused for this feature and you have collected results and confirmed edits have stopped as above. If replacement also fails, follow the stop procedure above.

After collecting fixes, the main agent reruns affected checks and updates evidence. Recheck with the same reviewer within one review stage. Record the decision, evidence and remaining P3 in `review.md` and P3 in state. Require explicit acceptance with no P0-P2.

## Revalidate main

Repeat the clean main and fetch checks before integration, on resume and whenever main changes. Set `integration-blocked` on divergence. If main is not an ancestor, the main agent runs rebase. With HEAD detached during a conflict, both main agent and implementer must verify before writes that the designated feature worktree has a rebase in progress for that feature branch. Stop if the target cannot be verified. Stop and replan if approved intentions conflict. Only implementers edit conflicting content. The main agent stages and continues rebase after collecting results and confirming edits have stopped.

Read main's current spec at that SHA and compare with approved intent, impact and resulting tree even for `No change` or an unchanged diff. Use relevant linked specs for rationale. Consult project guidance and ask about material gaps. Replan conflicting intentions.

Record examined main SHA, semantic effects and rerun or reuse decisions in verification and review records. For changed effective merge diff or relevant intent, constraints or criteria use a new reviewer. Otherwise refresh acceptance at the new HEAD with the previous reviewer if available. Repeat if main advances.

## Integrate

Only for a clean verified and accepted HEAD set `integration-ready`, `validated_feature_head` and `validated_main_sha`. For required smoke confirm safe local commands within the plan limit (default 60 seconds) using measured eval time or a separate run. For `smoke_required: false` replace smoke arguments with `--skip-smoke` or `-SkipSmoke`. Never downgrade recovery policy. Proceed without reconfirmation.

```text
scripts/integrate-feature.sh \
  --metadata-dir <git-common-dir>/dev-plan-workflow \
  --feature-id <id> \
  --main-worktree <main-path> \
  --feature-worktree <feature-path> \
  --expected-main <validated-main-sha> \
  --expected-feature <validated-feature-head> \
  --feature-title '<state-title>' \
  --main-branch main \
  --smoke '<command>' [--smoke '<command>' ...]
```

```powershell
& "$SkillDir/scripts/integrate-feature.ps1" -MetadataDir $MetadataDir -FeatureId $FeatureId -MainWorktree $MainWorktree -FeatureWorktree $FeatureWorktree -ExpectedMain $ExpectedMain -ExpectedFeature $ExpectedFeature -FeatureTitle $FeatureTitle -MainBranch main -Smoke $SmokeCommands
```

- `integrated`: verify the squash commit against validated main and feature tree. Atomically record terminal state with `integrated_main_sha` distinct from feature HEAD, then remove `integration.complete`. For marker recovery verify Git and rerun the same helper call.
- `stale-main` or `not-fast-forward`: revalidate. `smoke-rolled-back`: set `needs-replan`. `recovery-required`: block integration until recovered. Stop on other failures.
- For pending recovery reuse the arguments with `--recover-pending finish` or `--recover-pending rollback` (`-RecoverPending finish` or `-RecoverPending rollback`) as chosen. Never skip required smoke.

Do not automatically push or delete the branch or worktree.
