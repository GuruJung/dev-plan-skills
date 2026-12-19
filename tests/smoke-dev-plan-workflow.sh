#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd -P)
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/workflow-smoke.XXXXXXXX")
trap 'rm -rf -- "$sandbox"' EXIT
export DEV_PLAN_WORKFLOW_TARGET_ROOT="$sandbox/skills"
export DEV_PLAN_WORKFLOW_BACKUP_ROOT="$sandbox/backups"
"$repo/scripts/install-global-skills.sh"
"$repo/scripts/install-global-skills.sh" --check
sandbox=$(cd "$sandbox" && pwd -P)
helpers=$sandbox/skills/implement-dev-plan/scripts
checker=$sandbox/skills/save-dev-plan/scripts/check-path.sh
"$checker" "$sandbox" skills/implement-dev-plan/scripts/promote-spec.sh file
main=$sandbox/main
feature=$sandbox/feature
id=20261213-smoke
metadata=$main/.git/dev-plan-workflow
plan=$metadata/plans/$id
git init -qb main "$main"
git -C "$main" config user.name Test
git -C "$main" config user.email test@example.invalid
git -C "$main" config commit.gpgSign false
git -C "$main" commit -q --allow-empty -m Initial
git -C "$main" worktree add -qb "feature/$id" "$feature"
"$checker" "$main/.git" "dev-plan-workflow/plans/$id" new
mkdir -p "$plan"
printf 'Plan\n' >"$plan/plan.md"
printf 'Spec\n' >"$plan/spec.md"
"$checker" "$main/.git" "dev-plan-workflow/plans/$id/plan.md" file
"$helpers/promote-spec.sh" --feature-id "$id" --metadata-dir "$metadata" --feature-worktree "$feature"
"$helpers/integrate-feature.sh" --feature-id "$id" --metadata-dir "$metadata" \
  --feature-worktree "$feature" --main-worktree "$main" --feature-title Smoke \
  --expected-main "$(git -C "$main" rev-parse HEAD)" --expected-feature "$(git -C "$feature" rev-parse HEAD)" \
  --smoke "test -f docs/dev-plans/specs/$id/spec.md"
[[ -f "$plan/integration.complete" && ! -f "$plan/plan.md" ]]
"$repo/scripts/uninstall-global-skills.sh"
for skill in create-dev-plan save-dev-plan implement-dev-plan; do
  [[ ! -e "$sandbox/skills/$skill" ]]
done
