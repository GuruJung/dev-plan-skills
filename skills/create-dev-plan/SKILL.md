---
name: create-dev-plan
description: Use @Plan to interview the user and produce a standard or native-goal-loop development plan that separates a durable feature spec from a local implementation plan, with an approved save-then-implement handoff. Use only when the user explicitly invokes "$create-dev-plan".
---

# Create Dev Plan

Use the user's current conversation language for questions, status, and prose artifacts unless the user explicitly requests another language. Preserve commands, identifiers, paths, enum values, and YAML or JSON keys exactly.

Specify eval and smoke commands for the actual environment. Use Bash on Linux and macOS and PowerShell on Windows. Do not assume Git Bash or WSL on Windows.

## Start @Plan for this feature

1. Reuse the active OpenAI `@Plan` workflow for this request, including a simultaneous mention. Continue its brief and interview. For a new feature start fresh unless the user identifies a brief to reuse. Installation or an unrelated earlier mention does not mean planning has started.
2. Otherwise invoke `@Plan` once with the original request in this conversation if the host supports it. If the outcome is uncertain, check for an existing run or brief before proceeding. Do not start a second run or chat.
3. Without a direct invocation mechanism, automatically load the enabled official `plan:plan` skill. Resolve its origin, enabled status and actual path through the host's active skills and plugin inventory (for example, `skills/list` and `codex plugin list --json`). Verify the OpenAI provider, not just a matching name. Read its `SKILL.md` and required relative guides, including software planning and the applicable brief guide. Apply them here without claiming the host activated its UI. Never pin a version or home path, enable a plugin, or pick a cached copy by directory name.
4. If activation is unresolved, the official skill is missing, disabled or ambiguous, or required instructions are unreadable, stop without repository changes. Explain the cause and how to retry with the official `@Plan` and `$create-dev-plan` together.

On success, proceed directly to the current spec and repository investigation without another prompt. Use `@Plan` for research, interviewing, brief updates and final review. Keep one Page or Markdown brief. Keep Markdown and supporting materials outside the working tree and workflow metadata. While planning, change only planning documents. Do not persist execution artifacts, create branches or implement.

## Ground the interview

When `docs/dev-plans/current-spec.md` exists, read it first for current product intent. Read only `docs/dev-plans/specs/*/spec.md` documents that are relevant to the task and linked from the current spec when decision rationale is needed. Do not infer intent outside current-spec coverage from code; ask the user when that intent is material.

Check actual behavior against relevant code and tests. Do not require prior Pages to plan from a fresh clone.
After exploration, classify the feature type:

- `standard`: a bounded implementation with semantic acceptance criteria;
- `goal-loop`: repeated implementation or tuning against a measurable target.

When the type is clear, select it directly, briefly report the selection, and continue with that interview. Only when it remains unclear after exploration, require a choice between `standard` and `goal-loop`. Localize displayed labels while preserving these internal values and use structured user input when available. Do not offer another type.

The type-specific instructions below are additional matters to resolve; they do not limit the scope of questions to those items.

## Separate durable intent from execution information

Classify each requirement and decision using these rules:

- Put outcomes, observable behavior, public contracts, exclusions, constraints, failure and recovery expectations, decision rationale, and semantic acceptance criteria that must survive a complete implementation replacement in `Tracked Feature Spec`.
- Put code-derived files, symbols, internal flow, implementation order, commands, checkpoints, one-time budgets, and operational procedure in `Local Implementation Plan`.
- Do not put short-lived execution choices in the tracked spec or present implementation details as current product intent.

## Interview a standard feature

Separate the finalized intent into the two artifacts and assess verification needs below.

## Interview a goal-loop feature

In the durable feature spec, fix the outcome, metric and unit, optimization direction, numeric target and tolerance, correctness, performance, and quality guardrails, allowed and forbidden changes, and compatibility constraints.

In the local plan, fix the reproducible baseline and measurement commands, success interpretation, at least one of maximum iterations, wall-clock duration, or token budget, best-so-far comparison and checkpoint rules, tie-breaker, reporting, stopping, and re-planning conditions. Assess the need for separate final eval and post-integration smoke independently using the criteria below, while retaining target and guardrail measurement.

Inspect likely eval cost and recommend concrete budget choices. Do not choose a default when the user is silent. Require explicit approval of at least one numeric budget and include a native token budget only when the user approves a token count.

Construct a native goal objective of at most 4,000 characters. Include outcome, metric target, constraints, verification, and the future local plan path. Keep detailed experiment instructions in the plan.

Use this checkpoint policy:

- begin from a clean baseline commit;
- retain only guardrail-valid improvements as best-so-far commits;
- record every experiment result;
- restore failed or worse agent-owned experiments to the best checkpoint;
- stop rather than discard unexpected user or concurrent changes.

The native goal ends when target and guardrails are verified. Independent review and integration remain later `$implement-dev-plan` stages.

## Define verification contracts and prepare for review

Assess the need for eval and post-integration smoke independently. Based on applicable mandatory repository checks, actual change risk, and the usefulness of executable verification, specify `eval_required` and `smoke_required` as booleans in the local plan and briefly record why each is needed or omitted. Ask the user only about material uncertainty.

- For `eval_required: true`, fix executable commands and success conditions. For `false`, do not require a separate eval contract, but retain semantic acceptance criteria and suitable manual or semantic verification. Do not invent ceremonial commands.
- For `smoke_required: true`, fix commands that are safe and repeatable locally without deployment or irreversible external side effects, and a time threshold (default 60 seconds). Reuse eval commands or specify separate commands, with verified or reasonably expected execution within the threshold. A fast eval alone does not make smoke mandatory.
- For `smoke_required: false`, omit `smoke_threshold_seconds` and the smoke contract. Integrate and complete after applicable verification and independent review without another user confirmation.

Omitting a contract does not waive mandatory repository checks. Do not turn a failed check or unavailable environment into an unnecessary contract to pass. Reassess necessity if material risks emerge during execution.

For both feature types, read applicable `AGENTS.md`, overrides, and linked review documents. Connect change-relevant constraints, invariants, and risks concerning correctness, security, performance, maintainability, regressions, related call sites, and edge cases to spec acceptance criteria and local verification methods. Do not copy native review output JSON, finding style, or priority notation into plans. Independent review after implementation examines the entire change, beyond the plan checklist.

## Plan verification and resources by change impact

For both feature types, scope verification to change impact. Distinguish effects on result generation, acceptance criteria, inputs, and the execution environment, and assess file stability separately from validity under current criteria. Do not plan full content inspection of past artifacts solely because resource allocation changed.

For accumulated artifacts, fix evidence reuse conditions, affected-scope rechecks, and conditions for expanding to a full inspection in the local plan. For a low-risk change, evidence may be reused without another confirmation when previously verified completed artifacts remain valid under the applicable criteria and their recorded paths, sizes, and modification times match. This is not proof of content identity. Do not apply this assumption to files still being written, missing comparison records, unreliable modification times, or signs of damage. Missing records alone do not require an unnecessary full inspection; determine the scope needed to obtain evidence. For changed acceptance criteria, assess whether existing measurements suffice for reevaluation; for changed generation logic, assess whether new requirements also apply to past results.

Consider verification cost and plan to run independent checks in parallel within approved CPU, memory, and I/O limits; record why parallel execution is unsuitable when applicable. For accumulated artifacts or multiple resources, specify verification resource limits and control units in the local plan. Adapt reusable evidence and metadata records and interrupted-check resumption to the target project without imposing a new shared format. Do not add these management procedures to tasks without these conditions.

When allocating resources, plan independent allocation, stop, and resume state by host and resource type, including device identifiers when individual GPU control is needed. Changing one unit must not automatically change another unit's allocation or active state. Separate processes are not required. The default stop blocks new assignments to that resource and waits for running work to finish; assess safe interruption, checkpointing, and reassignment separately for immediate-release requests. If actual shared dependencies make an impact unavoidable, identify its scope and necessary actions, and apply the same allocation boundaries to verification work.

Preserve mandatory repository checks, explicit full-content inspection contracts, target and guardrail measurement, and independent review of the entire change. Explicitly agree on changes to existing contracts, and plan to report actual execution separately from evidence reuse.

## Fix current-spec impact

In `Tracked Feature Spec`, make `Current Spec Impact` state exactly which current intentions to add, replace, or remove in `docs/dev-plans/current-spec.md`. When no current spec exists, include creation of the initial file with coverage limited to decisions made under the new system and the current intent introduced by this feature.

When `Current Spec Impact` is `add`, `replace`, or `remove`, plan to make the prose language of the entire current spec, including retained content, match the predominant prose language of the tracked feature spec. Exclude frontmatter, code blocks, commands, paths, identifiers, enum values, and YAML or JSON keys from language detection and do not translate them. When the predominant prose language is unclear, ask the user which current-spec language to use. Preserve the meaning of existing current intent, coverage, and decision rationale, and do not create a partially translated mixed-language document.

For a pure refactor or another change that preserves current intent, write `No change` and state the invariants to preserve. In that case, do not translate the current spec even when its language differs from the feature spec, and do not plan a provenance-only or timestamp-only current-spec edit.

## Finalize the plan

Generate `YYYYMMDD-<slug>` from the feature title. Inspect `<git-common-dir>/dev-plan-workflow/plans/`, `docs/dev-plans/specs/<id>/spec.md` in the main worktree, branches, and registered worktrees read-only. Append `-2`, `-3`, and so on for a collision.

Allow only `standard` or `goal-loop` in final frontmatter:

```yaml
---
feature_id: <id>
title: <title>
feature_type: <standard-or-goal-loop>
base_branch: main
spec_path: docs/dev-plans/specs/<id>/spec.md
current_spec_path: docs/dev-plans/current-spec.md
plan_path: <git-common-dir>/dev-plan-workflow/plans/<id>/plan.md
eval_required: true
smoke_required: true
smoke_threshold_seconds: 60
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
---
```

The booleans above are examples; replace each with the assessed value and omit the threshold when smoke is unnecessary. Specify both booleans in new plans.

Include these two top-level sections:

1. `Tracked Feature Spec`: summary, requirements and exclusions, `Current Spec Impact`, user decisions, and acceptance criteria.
2. `Local Implementation Plan`: implementation approach, work sequence, verification needs and methods, necessary contracts, and execution decisions.

Include a localized `User Decisions` section in every tracked spec. Record the decision topic, the user's selection, any stated reason or tradeoff, and its scope. When no reason was given, say so instead of inventing one. Do not record repository facts or agent defaults as user decisions.

For a goal loop, put durable target and guardrails in the tracked spec and the complete `Goal Contract`, including native objective and budgets, in the local plan.

## Final review and handoff

Before `@Plan` asks for implementation approval, finish research and resolve every decision required for storage. Put the complete frontmatter and both sections above in the same brief. Keep the exact top-level headings `Tracked Feature Spec` and `Local Implementation Plan`. In a Page, use a leading YAML code block for the frontmatter. Keep the full reviewed text or a verifiable revision reference in this conversation for comparison. Never substitute a summary for the source.

Only after checking all required fields, present the `@Plan` final summary and link to the complete brief. This is the first point at which the plan can be saved. Explain the save-only option (`$save-dev-plan`) and the scope of implementation approval before the plugin's approval question. Approval covers saving, branch and worktree creation, implementation, evaluation, independent review and local integration of this plan.

Only the user's implementation choice or explicit request in their own words for this latest reviewed plan in this conversation authorizes the automatic handoff. Recheck the brief and comments (or reread Markdown) before acting. Return to review on material changes or reopened decisions. Stop if identity or content cannot be verified. Agreement with a detail, a `done` status or the marker alone grants no execution authority.

If the user explicitly requests `$save-dev-plan`, finish planning and perform only that save. On implementation approval, delegate to `$save-dev-plan` first. Only after a successful save or verified reuse may it delegate once to `$implement-dev-plan` with the resolved ID, without another confirmation. Never implement directly. If automatic handoff is unavailable, explain how to save explicitly and then run `$implement-dev-plan <id>` with the reported ID. Resolve any save failure or mismatch first.
