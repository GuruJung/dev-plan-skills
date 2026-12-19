---
name: save-dev-plan
description: Save the latest reviewed dev plan only on explicit "$save-dev-plan" requests or an approved same-conversation create-dev-plan handoff.
---

# Save Dev Plan

Use the user's language unless asked otherwise. Preserve commands, paths, identifiers, enums and keys.

## Verify authority and source

An explicit `$save-dev-plan` invocation is save-only. Automatic implementation requires the user's `@Plan` implementation choice or explicit request to implement the latest reviewed `$create-dev-plan` brief in this conversation. Save-only takes precedence. Comments, general agreement, `done` and the following required metadata do not authorize execution.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

Require the final summary and full brief link here. Reread the same Page and relevant comments or the same Markdown file. Compare with the full reviewed source or verified revision. Return material changes, reopened decisions or omissions to `$create-dev-plan` for review and a fresh request. Stop without writing if identity or content is uncertain. Never reconstruct from a summary.

Only for automatic handoff, before writing, read `../implement-dev-plan/SKILL.md` beside this skill and verify `name: implement-dev-plan`. Stop if invalid or missing. Do not install or search elsewhere.

## Validate the plan

Read frontmatter from the leading YAML block on a Page. Require the fields below with the reviewed values, `plan_path: <git-common-dir>/dev-plan-workflow/plans/<id>/plan.md`, the handoff and both complete sections:

- `Tracked Feature Spec`: intent, `Current Spec Impact`, user decisions and semantic acceptance criteria.
- `Local Implementation Plan`: approach, sequence, verification methods and reasons for both booleans. Require commands and success criteria for eval when enabled. Require safe local commands and a time limit for smoke when enabled. Otherwise omit that contract and any disabled smoke threshold. Retain mandatory checks.
- For `goal-loop` require durable targets and guardrails plus the local `Goal Contract` with objective and approved numeric budgets.

## Resolve the destination

Before accessing Git metadata or tracked specs, run this skill's `scripts/check-path.sh ROOT RELATIVE MODE` (Bash) or `scripts/check-path.ps1 ROOT RELATIVE MODE` (PowerShell). Use the physical absolute Git common directory or registered worktree as ROOT and a contract-relative path. Require `dir` or `file` for existing paths, `new` for creation, `probe-dir` or `probe-file` for optional paths (`present` or `missing`). Stop on any failure. Require IDs matching `^[0-9]{8}-[a-z0-9][a-z0-9-]*$` before constructing paths. Check parents before listing, then each candidate and artifact, including tracked specs and staging files.

1. Under `<git-common-dir>/dev-plan-workflow/plans/` check the proposed ID, its numeric suffixes and IDs previously reported for this exact plan here, even if a save was interrupted.
2. Reuse exactly one complete match. Normalize only ID-bearing fields and paths. Compare schema-v2 state, ID, paths, type, both booleans, temporary or committed spec and local plan against the reviewed split below. Only terminal state or valid `integration.complete` allows a missing plan, with identity confirmed by state, spec and this review.
3. Stop for recovery on multiple matches, a reported ID mismatch, invalid paths, partial or nonboolean policy, or inconsistent plan and state. Never overwrite without explicit approval.
4. With no match, resolve metadata, tracked spec, branch or worktree collisions using `-2`, `-3`, etc. Update all ID-bearing fields and paths consistently.

## Publish atomically

Write UTF-8 without BOM, LF, in a unique staging directory under `plans/`. Copy each reviewed section verbatim with its own frontmatter. Substitute resolved values, including both booleans and the applicable threshold.

`spec.md` holds only `Tracked Feature Spec`:

```yaml
---
feature_id: <id>
title: <title>
feature_type: <standard-or-goal-loop>
current_spec_path: docs/dev-plans/current-spec.md
---
```

`plan.md` holds only `Local Implementation Plan`:

```yaml
---
feature_id: <id>
title: <title>
feature_type: <standard-or-goal-loop>
base_branch: main
spec_path: docs/dev-plans/specs/<id>/spec.md
current_spec_path: docs/dev-plans/current-spec.md
eval_required: true
smoke_required: true
smoke_threshold_seconds: 60
---
```

Initialize `state.json`:

```json
{
  "schema_version": 2,
  "id": "<id>",
  "title": "<title>",
  "feature_type": "<standard-or-goal-loop>",
  "eval_required": true,
  "smoke_required": true,
  "status": "planned",
  "base_branch": "main",
  "branch": "feature/<id>",
  "worktree": null,
  "spec_path": "docs/dev-plans/specs/<id>/spec.md",
  "current_spec_path": "docs/dev-plans/current-spec.md",
  "created_at": "<ISO-8601>",
  "updated_at": "<ISO-8601>",
  "last_checkpoint": null,
  "validated_feature_head": null,
  "validated_main_sha": null,
  "integrated_main_sha": null,
  "last_failure": null,
  "remaining_p3": [],
  "goal": null
}
```

For `goal-loop` set `goal` as follows, filling the approved objective, budgets and baseline. Leave unselected limits null.

```json
{
  "objective": "<approved-native-objective>",
  "native_status": "not-started",
  "budgets": {
    "max_iterations": null,
    "max_wall_time_seconds": null,
    "token_budget": null
  },
  "iterations_used": 0,
  "elapsed_seconds": 0,
  "baseline_metric": null,
  "best_metric": null,
  "best_checkpoint": null,
  "last_measurement": null,
  "stop_reason": null
}
```

Verify all three files against the review, then atomically rename staging to the unused destination. On failure clean up only your staging. Do not change worktrees, branches or index, implement, test, commit or push during save.

## Finish

- Save-only: report ID, temporary spec and plan paths, final `spec_path` and the manual command `$implement-dev-plan <id>`. Stop.
- Approved handoff: immediately delegate once to the verified sibling `$implement-dev-plan` with the resolved ID after successful save or verified reuse. Preserve its safety stops. No extra confirmation. If already dispatched, report status. Never start on failure, mismatch or pending recovery.
