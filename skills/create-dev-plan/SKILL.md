---
name: create-dev-plan
description: 'Plan a change with @Plan, separating durable intent from local execution. Use only on explicit "$create-dev-plan" requests.'
---

# Create Dev Plan

Use the user's language unless asked otherwise. Preserve commands, paths, identifiers, enums and keys.

## Start planning

1. Continue the brief and interview if OpenAI `@Plan` is active for this request or selected alongside this skill. Installation or unrelated mentions do not count. Start fresh for a new feature unless the user specifies a brief.
2. Otherwise automatically load the enabled official `plan:plan` instructions here. Verify OpenAI origin, enabled status and actual path in the active skill and plugin inventories (`skills/list`, `codex plugin list --json`). Read `SKILL.md` and required relative guides, including software and the selected brief format. Never pin a path or version, guess from names or cache, enable plugins or claim UI activation.
3. If unavailable, ambiguous, disabled or unreadable, stop without repository changes. Explain why, how to check installation and how to retry with `@Plan` and `$create-dev-plan` together.

Follow `@Plan` from research through final review without another prompt. Edit only one Page or Markdown brief and its supporting material. Keep drafts and supporting files outside the worktree and workflow metadata.

Read `docs/dev-plans/current-spec.md` first if present. For rationale consult only relevant `docs/dev-plans/specs/*/spec.md` linked there. Check code, tests, applicable `AGENTS.md`, overrides and review guides. Ask about material gaps in intent. No previous Page is required.

Choose and announce `standard` for bounded work or `goal-loop` for repeated optimization against a measurable target. Only if still unclear, ask the user to choose between these two using localized labels and structured input when available.

## Capture decisions

Interview beyond this checklist as needed. Keep these exact top-level headings:

- `Tracked Feature Spec`: summary, requirements, exclusions, observable contracts, constraints, failure and recovery behavior, rationale and semantic acceptance criteria that survive reimplementation. Include localized `User Decisions` with each topic, choice, scope and stated tradeoff or reason (note if unstated). Exclude agent defaults and repository facts from decisions.
- `Local Implementation Plan`: approach, affected files and symbols, sequence, commands, checkpoints, budgets, verification and execution decisions.

In `Current Spec Impact` specify exactly what to `add`, `replace` or `remove`. Plan a missing current spec scoped to decisions under this system including the new intent. Preserve coverage, retained meaning and rationale. Match all prose to the feature spec's predominant language. Ignore and preserve frontmatter, code, commands, paths, identifiers, enums and keys. Ask if unclear. For unchanged intent write `No change` and list invariants. Do not translate or touch the current spec then.

### Goal-loop additions

- Spec: outcome, metric, unit, direction, target, tolerance, correctness, performance and quality guardrails, permitted and forbidden changes, compatibility.
- Local `Goal Contract`: reproducible baseline and measurement commands, success and tie rules, reporting, checkpoints, stopping and replanning. Estimate cost and propose budgets. Require explicit approval of at least one numeric limit (iterations, elapsed time or tokens). Set a native token budget only for an approved token count.
- Native objective (at most 4,000 characters): outcome, target, constraints, verification and future local plan path. Start from a clean commit, log every trial, keep only valid improvements and restore worse or failed agent changes to the best commit. Stop on unexpected changes. Verify target and guardrails before closing the goal. Review and integration follow separately.

## Plan verification

Map relevant review rules and risks (correctness, security, performance, maintenance, regressions, callers and edge cases) to acceptance criteria and checks. Keep review output formats out of the plan. Retain mandatory checks, agreed full inspections, goal measurements and independent review of the entire change. Get agreement before changing contracts.

Use risk, mandatory checks and usefulness to decide and justify each boolean separately. Use Bash on Linux/macOS and PowerShell on Windows. Ask only about material uncertainty.

- `eval_required`: if true specify commands and success criteria, otherwise manual or semantic checks.
- `smoke_required`: if true specify safe, repeatable local commands without deployment or irreversible effects and a feasible time limit (default 60 seconds). Fast eval alone is insufficient. If false omit the threshold and smoke contract. Integrate after verification and review without reconfirmation.

Scope rechecks by changes to generation, inputs, environment and criteria. Plan parallel independent checks within CPU, memory and I/O limits or explain why not. For accumulated results, define when evidence remains valid, which metadata supports reuse and resumption, and when to expand inspection. Reuse only complete, verified, still-valid evidence with reliable matching paths, sizes and mtimes on low-risk changes. Metadata cannot prove identical content. Evaluate existing measurements before reruns. Report fresh and reused evidence separately.

For multiple resources specify limits and independent allocation, stop and resume by host and type, down to device IDs when needed. Cover verification too. Default to draining active work. For immediate release assess interruption, checkpoints and reassignment. Identify unavoidable shared effects.

## Final review

Derive `YYYYMMDD-<slug>` from the title. Check Git metadata, main's spec path, branches and registered worktrees read-only. Append `-2`, `-3`, etc. on collision.

Start the brief with this frontmatter (leading YAML code block on a Page). Substitute the chosen type and actual verification policy.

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

Complete all fields, decisions and both sections. Keep the full reviewed source or a verifiable revision in this conversation. Present the `@Plan` summary and link to the full brief. Only now may it be saved. Before asking for approval, explain save-only and the scope of approval: saving, branch and worktree creation, implementation, evaluation, independent review and local integration.

- An explicit `$save-dev-plan` request saves only.
- Only the user's implementation choice or explicit request to implement this latest review here authorizes automatic handoff. Agreement on details, comments, `done` and metadata never suffice.
- Recheck the source and comments. Reopen review on material changes or reopened decisions. Stop if identity or content is uncertain.
- Delegate to `$save-dev-plan`. Only after successful save or verified reuse may it invoke `$implement-dev-plan` once with the resolved ID without reconfirmation. Never implement directly. Resolve failures or mismatches first. If automation is unavailable, explain manual save followed by `$implement-dev-plan <id>`.
