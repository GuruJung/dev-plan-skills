---
name: implement-dev-plan
description: Prepare, implement, evaluate, independently review, and integrate a saved new-format durable feature spec and local implementation plan, or diagnose and resume interrupted implementation. Use only when the user explicitly invokes "$implement-dev-plan", optionally with a feature ID, or an approved same-conversation `$save-dev-plan` handoff delegates it.
---

# Implement Dev Plan

Keep responsibility for the overall implementation and final result in the main conversation. You may delegate independent exploration, analysis, verification, and implementation subtasks to subagents when useful. Decide whether and how to delegate using native capabilities and applicable instructions; do not require delegation for every task.

Use the user's current conversation language for questions, status, and prose artifacts unless another language is requested. Preserve commands, identifiers, paths, enum values, and YAML or JSON keys exactly.

On Linux and macOS run the .sh commands below with Bash. On Windows run the corresponding PowerShell commands below directly. Resolve absolute helper paths relative to this SKILL.md directory and do not rely on Git Bash or WSL. Reject reparse points including junctions during path validation and check every helper exit code.

## Resolve the feature

Run only when either condition is true:

1. The user explicitly invoked `$implement-dev-plan [<feature-id>]`.
2. The latest finalized same-conversation `$create-dev-plan` plan contains the handoff below, the user chose implementation in `@Plan` or explicitly requested it in their own words for that latest reviewed brief, and `$save-dev-plan` delegated execution with the resolved ID immediately after newly saving that plan or verifying its existing saved artifacts.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

For delegation, require the verified, unchanged reviewed plan and matching saved ID. Reject a draft, a reopened decision, a direct save alone, `continuation: save-only` or an already dispatched handoff. A comment or `done` is not approval. Do not infer selection or save success from the marker alone, and do not carry handoff authority into a new conversation or an ordinary implicit invocation. For a delegated invocation, use the resolved ID from `$save-dev-plan` as an explicit ID.

Resolve the absolute common Git directory and find an ID under `<git-common-dir>/dev-plan-workflow/plans/` in this order:

1. explicit ID;
2. the most recently planned, saved, or run feature in the conversation;
3. the feature associated with the current registered worktree;
4. the only nonterminal feature;
5. otherwise, show candidates and ask the user to choose.

Reject an unknown ID. Require `state.json` to have `schema_version` exactly `2` and `feature_type` equal to `standard` or `goal-loop`. For a nonterminal feature, require plain local `plan.md`, except that a plain `integration.complete` marker permits a missing plan for integration recovery below. Require either temporary `spec.md` or a committed tracked spec at the state's `spec_path`. When required new artifacts are missing or invalid, do not infer content or search other paths; stop without changes.

Check `eval_required` and `smoke_required` in the plan and state. These independent booleans must agree across artifacts. When both fields are absent from existing schema-v2 artifacts, interpret both as `true` under the existing contract without weakening it retroactively. Stop without changes for a partially missing pair or mismatched types or values. When completion recovery permits a missing plan, compare the state policy with the marker's smoke mode.

## Prepare a planned feature

When state is `planned`:

1. resolve the absolute common Git directory and registered worktrees;
2. find exactly one worktree with `refs/heads/main`;
3. add `/.worktrees/` once to `<git-common-dir>/info/exclude`;
4. require main to have a commit and be clean, including non-ignored untracked files;
5. fetch `origin/main` when configured, fast-forward local main when behind, and stop when refs diverge;
6. use branch `feature/<id>` and worktree `<main-worktree>/.worktrees/<id>`;
7. reuse both only when they exist and map consistently; if only one exists or either conflicts, stop without deletion, movement, reset, or overwrite;
8. otherwise create them with `git worktree add -b`;
9. complete feature-spec promotion below;
10. atomically set state to `prepared` and record canonical worktree, branch, spec-commit checkpoint, and timestamp.

Continue directly into implementation after preparation.

## Promote the feature spec

Resolve bundled `scripts/promote-spec.sh` relative to this SKILL.md and invoke it by absolute path:

```text
scripts/promote-spec.sh \
  --metadata-dir <git-common-dir>/dev-plan-workflow \
  --feature-worktree <feature-path> \
  --feature-id <id>
```

```powershell
& "$SkillDir/scripts/promote-spec.ps1" -MetadataDir $MetadataDir -FeatureWorktree $FeatureWorktree -FeatureId $FeatureId
```

The helper verifies that every path component through Git common metadata and `plans/<id>` is a plain directory. It atomically copies temporary `spec.md` to the contract path `docs/dev-plans/specs/<id>/spec.md`, stages only that path, and creates commit `docs(spec): add <id>`. After verifying the commit and clean worktree, it removes only temporary spec and retains local `plan.md`. It preserves all artifacts and stops for another change, a conflicting destination, a symlink, a missing local plan, or commit failure.

On re-entry, when only tracked spec remains, require it to be committed at HEAD and use it as authoritative intent. When temporary and tracked specs both exist, use the helper to verify equality and finish promotion. Stop when they differ. Begin implementation and checkpoints from the spec commit.

Use the canonical feature worktree for every repository read, edit, command, test, and commit. Verify the expected branch before mutations.

Apply the same canonical feature worktree and approved scope to delegated work. Separate change scopes and avoid concurrent edits to the same file. Only the main conversation may update shared execution metadata, stage or commit, manipulate branches, create or restore checkpoints, or invoke the integration helper.

Before creating or restoring checkpoints, final verification, or independent review, collect delegated results and confirm that all ongoing change work has finished. Do not start new change work during final verification, review, or integration; if changes are needed, return to implementation and refresh the affected evidence.

## Apply current-spec impact

Before implementation, read `Current Spec Impact` from the tracked feature spec.

- Determine the predominant prose language of the tracked feature spec body, excluding frontmatter, code blocks, commands, paths, identifiers, enum values, and YAML or JSON keys. When it is unclear, ask the user before modifying current spec.
- When current spec is absent, create `docs/dev-plans/current-spec.md` in the feature spec's prose language with coverage stating that only decisions made under the new system are authoritative there, plus the approved current intent introduced by this feature.
- For `add`, `replace`, and `remove`, preserve the meaning of retained current intent, coverage, and decision rationale while making all current-spec prose match the feature spec language, then apply the change as current-state statements. Do not translate commands, paths, or identifiers, create a partially translated mixed-language document, or retain chronology or superseded text. Link a relevant feature spec when rationale is needed in current context.
- For `No change`, do not translate current spec even when its language differs; preserve the named invariants and do not edit current spec.
- When latest main's current spec conflicts semantically, do not choose an intent silently; re-plan. The comparison in Revalidate main and build smoke below also applies to `No change`.

## Diagnose re-entry

Treat a newly prepared feature with no implementation, eval, or review evidence as a first run. Otherwise inspect:

- local plan, tracked feature spec, current spec, and state;
- worktree, branch, HEAD, and merge-base with main;
- staged, unstaged, and untracked changes and commits after the merge-base;
- authoritative eval and review HEADs and the main SHA examined for that verification and review;
- native-goal state for a goal loop;
- integration and rollback evidence.

Treat Git as source of truth. Show metadata mismatches and repair them only after the user chooses a recovery action. Never discard, reset, or remove feature work without explicit approval.

When `<git-common-dir>/dev-plan-workflow/integration.pending` exists, block other integrations and require the matching feature to choose integration completion under the recorded policy or main rollback.

When resuming unfinished implementation, reread main's current spec under Revalidate main and build smoke below and assess existing evidence validity. Follow the existing integration recovery procedure for completion-marker recovery.

## Verify and manage resources by change impact

Apply this policy to standard features, goal loops, and re-entry. Before rechecking, assess change impact on result generation, acceptance criteria, inputs, the execution environment, and existing artifacts. Distinguish file changes from result validity under current criteria; do not start full content inspection of past artifacts solely because resource allocation changed.

- For a low-risk change, evidence may be reused without rereading content or requesting confirmation each time when previously verified completed artifacts remain valid under the applicable criteria and their recorded paths, sizes, and modification times match. Metadata equality is not proof of content identity. Do not apply this assumption to files still being written, missing comparison records, unreliable modification times, or signs of damage.
- Start with changed, missing, or suspect files and dependent results. Expand checks as needed when impact cannot be bounded or affects the whole set, and record the reason for a full inspection. Missing records alone do not justify an unnecessary full inspection.
- When acceptance criteria change, reevaluate under the new criteria using existing measurements when sufficient. When generation logic changes, assess whether new requirements also apply to past results. Do not skip semantic verification merely because files are unchanged.
- When verifying new accumulated artifacts, record the paths, sizes, modification times, verification criteria, inputs, environment, and evidence provenance needed for reuse in a form suitable for the target project. On resumption, reuse valid completed evidence and check unfinished or invalidated scopes. Do not impose separate management procedures on tasks without accumulated artifacts.
- Run independent checks in parallel within approved CPU, memory, and I/O limits. Record why parallel execution is unsuitable due to contention with running work, dependencies, or tool constraints. Report actual checks separately from reused evidence, including scope, rationale, and remaining uncertainty.

Preserve mandatory repository checks, explicit full-content inspection contracts, target and guardrail measurement, and independent review of the entire change. Explicitly agree on any necessary change to an existing contract; reuse must not relabel failure or missing execution as success.

When allocating resources, manage allocation, stop, and resume state independently by host and resource type, including device identifiers when individual GPU control is needed. Changing one unit must not automatically change another unit's allocation or active state. Preserve logical independence without requiring separate processes.

The default stop blocks new assignments to that resource and waits for running work to finish. Distinguish the stop request from completed resource release, and do not reset other units' settings on resumption. For immediate-release requests, assess safe interruption, checkpointing, and reassignment for that resource without stopping unrelated resources. If actual shared dependencies make an impact unavoidable, disclose its scope and take only necessary actions. Apply the same resource allocation boundaries to verification work.

## Implement a standard feature

Implement autonomously within the local plan while treating feature spec and current spec as authoritative intent. Ask when intent must be reinterpreted, an unsafe decision is required, or progress genuinely stalls.

Perform the applicable verification in the plan. For `eval_required: true`, run the full eval contract and record command, result, duration, feature HEAD, and timestamp in `eval-results.json`. For `false`, do not require this file; retain actual evidence such as manual or semantic review and the omission reason. Preserve mandatory repository checks and never relabel failure or unavailable environments as unnecessary. Reassess contract necessity if material new risks emerge. Require a clean worktree and logical commits before authoritative review.

## Run a native goal loop

Before code changes, read the complete local `Goal Contract` and tracked target and guardrails.

When goal tools exist, query the active goal. Adopt it only when feature ID and objective match. Do not replace another unfinished goal; require a pause, clear, or stop choice. When no goal exists, create it from the approved objective and pass a token budget only when an approved token count exists. Without goal tools, print the exact `/goal <objective>` and wait for the user to start it.

Run experiments that modify the same worktree sequentially, without overlapping checkpoint restoration. Start each experiment from clean baseline or current best checkpoint and change only the approved search space. Record measurement and guardrails, parameters, metric, duration, budget usage, and HEAD. Retain only valid improvements as best commits and restore failed or worse agent-owned changes to the best checkpoint. Never overwrite unexpected user or concurrent changes.

Enforce every budget. When budget is exhausted before target, do not mark complete; require re-planning or goal pause, edit, or clear. When target and guardrails are reproducibly verified, mark the goal complete, report final token usage returned by the goal tool when a token budget exists, and continue with applicable final verification, independent review, and integration.

## Bind results and run independent review

Bind verification and review results to a clean feature HEAD and mark them stale after changes. At the new HEAD, reassess change impact and satisfy applicable contracts. Unaffected individual evidence may be linked into the new verification record with provenance, scope, and rationale under the reuse conditions above, but never record a past run as having run at the new HEAD or carry forward the old review approval unchanged. For a goal loop, verify target, guardrails, and applicable final checks at the verified best checkpoint.

After completing applicable verification, create one reviewer subagent that did not participate in implementing this change and has isolated implementation context, and provide only the following. An implementation agent's own checks do not replace final independent review. Independent review still applies without a separate eval contract; never present absent results as passed.

- tracked feature spec and acceptance criteria, distinguishing current spec at the examined main SHA from the final current spec at feature HEAD;
- comparison ref and feature HEAD;
- complete merge diff target;
- actual verification evidence and contract omission reasons, including eval results when applicable.

The reviewer must work read-only and must not modify files, commit, push, post comments, or delegate. It must read applicable root and scoped `AGENTS.md`, overrides and linked review guidance, spec, current spec, and actual verification evidence, then inspect the complete diff from merge-base through feature HEAD, surrounding code for every changed path, relevant tests, and call sites. It must continue through the whole diff after finding the first issue and keep cited lines minimal and overlapping the reviewed diff.

The reviewer must compare final code and current spec against latest main's current intent and this feature's approved `Current Spec Impact`, checking semantic conflicts and omitted prior intent. It must also examine evidence reuse conditions, affected scope, and the rationale for expanding checks or running them in parallel. Preserve full diff review, while choosing the scope of past artifact content reinspection by change impact and actual evidence.

Judge proportionately to the repository context and change risk, and examine actual defects beyond the plan checklist. For a finding based on a project rule, also cite the original guidance file and minimal line range. Report a finding only when it has meaningful correctness, security, performance, or maintainability impact, is discrete and actionable, was introduced by this change, is demonstrated by a real scenario, and would probably be fixed by the author. Exclude speculation, pre-existing problems, intentional changes, and trivial style nits.

Order findings by severity and use `[P1] <imperative title> - path/to/file:line` with brief evidence. After findings, return an overall assessment, material test gaps or residual risk, and an explicit acceptance decision. P0 is a universal blocker, P1 urgent, P2 an ordinary defect, and P3 low impact. Accept only with no P0-P2. Fix P0-P2, rerun affected verification, and use the same reviewer for recheck during one uninterrupted review stage. Record P3 in `review.md` and state without blocking integration. If reviewer capability is unavailable, stop before integration.

## Revalidate main and build smoke

Find the unique clean main worktree and fetch `origin/main` when configured. Fast-forward when behind and stop as `integration-blocked` when diverged. Identify latest main's SHA and read `docs/dev-plans/current-spec.md` at that commit. Distinguish it from current spec modified in the feature, and read only relevant tracked feature specs linked from main's current spec when decision rationale is needed. If current spec is absent or material intent outside its coverage is unclear, consult existing specs and guidance, then ask the user about unresolved intent.

Rebase feature when main is not its ancestor. Compare latest main's current intent, this tracked feature spec's approved scope and `Current Spec Impact`, and the code and current spec after rebase. Apply this comparison to `No change` as well, checking semantic conflicts and omitted prior intent even without Git conflicts or an effective merge diff change. Fix defects within approved intent and recheck the affected scope; for conflicting approved intentions or conflicts that change intent, re-plan without silently choosing either side.

When main changed after authoritative verification, assess semantic impact against the previous verification and review basis and rerun or reassess applicable verification. Create a new reviewer when effective merge diff changed or when intent, constraints, or acceptance criteria relevant to this feature changed. Do not require a new reviewer solely for unrelated main changes, but refresh the final acceptance decision at the new HEAD rather than carrying forward the old approval unchanged. When a new reviewer is unnecessary, have the existing reviewer recheck the current HEAD; create a new reviewer if the existing one is unavailable. Apply the change-impact reuse conditions above to verification evidence.

In existing verification and review records, record the examined main SHA, semantic impact, and the scope and rationale for reruns and evidence reuse. If main changes again during verification or integration returns `stale-main` or `not-fast-forward`, repeat from the latest-main intent check in this section. Set `integration-ready`, `validated_feature_head`, and `validated_main_sha` only for a clean HEAD verified and accepted against that main.

Prepare the planned smoke contract only for `smoke_required: true`. Reuse commands based on latest successful eval durations or validate separate smoke commands before integration. Require at least one safe, locally repeatable command within the plan threshold (default 60 seconds), without deployment or irreversible external side effects. For `smoke_required: false`, do not create smoke; integrate after applicable verification and independent review without another user confirmation.

## Integrate

Invoke the bundled helper:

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

On Windows pass an array of PowerShell command strings with `-Smoke`. For skipped smoke use `-SkipSmoke` instead. Recover with `-RecoverPending finish` or `-RecoverPending rollback`. Legacy `-RecoverPending smoke` is also valid for required smoke. The same exit codes and recovery policy apply to both environments.

Pass `--smoke` to the `integrate-feature.sh` call above only for `smoke_required: true`. When the finalized plan says `false`, replace that call's `--smoke` arguments with `--skip-smoke`. Do not combine them.

The helper verifies that every path component through the feature metadata directory and local plan is plain. It creates a squash commit whose tree is the validated feature tree, whose only parent is validated main, and whose subject is `<state-title> (<id>)`, then fast-forwards main to that commit. When `commit.gpgSign=true`, it also signs the squash commit and stops without changing main or pending metadata if signing or signature verification fails. New `integration.pending` and `integration.complete` markers have six fields: validated main, validated feature HEAD, squash main SHA, both worktrees, and `required|skipped`. Interpret legacy five-field markers as `required`. A legacy four-field marker or invalid mode stops as `recovery-required` without changing any ref or metadata. A recovery call whose smoke mode differs from the marker also stops without changes; required smoke cannot be skipped.

After every required smoke passes or the approved skip path succeeds, the helper atomically records `integration.complete`, removes local plan and the pending marker, and returns `integrated` and `smoke_status=passed|skipped` while distinguishing validated feature HEAD as `feature` and squash main SHA as `head`. Skipping reports `smoke_count=0` and retains clean-state, SHA, tree, concurrency, signing, and path checks. With only a pending marker, when main is still validated main, advance to the recorded squash commit and finish under the recorded policy; when main is already the squash SHA, verify that commit and finish under the same policy. A valid completion marker recovers cleanup without rerunning completed smoke. Rollback keeps or restores main at validated main and preserves local plan. Recovery-required before marker creation also preserves local plan. Use the same arguments with `--recover-pending finish` or `--recover-pending rollback` for interrupted integration. Legacy `--recover-pending smoke` remains available only for required smoke recovery.

On `integrated`, atomically update state including `integrated_main_sha` and only then remove `integration.complete`. On re-entry with a completion marker, reproduce the result with the same helper call when Git and marker agree. Return to revalidation for `stale-main` or `not-fast-forward`; set `needs-replan` for `smoke-rolled-back`; block further integration until main recovery for `recovery-required`. Terminal state may omit local plan.

Do not push or delete the feature branch or worktree automatically. Write shared state atomically.
