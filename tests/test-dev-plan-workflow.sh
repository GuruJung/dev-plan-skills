#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

assert_absent() {
  [[ ! -e "$1" && ! -L "$1" ]] || fail "expected absent path: $1"
}

expect_failure() {
  local description=$1
  shift
  if "$@" >/dev/null 2>&1; then
    fail "$description"
  fi
}

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
promoter=$repo_root/skills/implement-dev-plan/scripts/promote-spec.sh
integrator=$repo_root/skills/implement-dev-plan/scripts/integrate-feature.sh
TMPDIR=$(cd "${TMPDIR:-/tmp}" && pwd -P)
test_root=$(mktemp -d "${TMPDIR:-/tmp}/dev plan workflow tests.XXXXXX")

cleanup() {
  case $test_root in
    "${TMPDIR:-/tmp}"/'dev plan workflow tests.'*) rm -rf -- "$test_root" ;;
    *) printf 'Refusing unsafe test cleanup: %s\n' "$test_root" >&2 ;;
  esac
}
trap cleanup EXIT

make_repo() {
  case_root=$test_root/$1
  mkdir -p -- "$case_root"
  git -C "$case_root" init -qb main
  git -C "$case_root" config user.name 'Dev Plan Workflow Test'
  git -C "$case_root" config user.email 'dev-plan-workflow@example.invalid'
  printf 'fixture\n' >"$case_root/README.md"
  git -C "$case_root" add README.md
  git -C "$case_root" commit -qm 'Create fixture repository'
}

# Preflight must inspect parents before following any candidate or recovery file.
checker=$repo_root/skills/save-dev-plan/scripts/check-path.sh
paths="$test_root/검사 paths"
mkdir -p "$paths/plans/example" "$paths/outside"
printf 'keep' >"$paths/outside/state.json"
printf 'state' >"$paths/plans/example/state.json"
[[ $("$checker" "$paths" plans/example/state.json file) == present ]]
[[ $("$checker" "$paths" plans/example dir) == present ]]
[[ $("$checker" "$paths" plans/new/plan.md new) == missing ]]
[[ $("$checker" "$paths" plans/new probe-dir) == missing ]]
assert_absent "$paths/plans/new"
expect_failure 'overwrote existing ID' "$checker" "$paths" plans/example new
expect_failure 'accepted absent state' "$checker" "$paths" plans/new/state.json file
expect_failure 'accepted directory as file' "$checker" "$paths" plans/example probe-file
expect_failure 'accepted file as parent' "$checker" "$paths" plans/example/state.json/child new
expect_failure 'escaped via missing parent' "$checker" "$paths" missing/../../outside new
expect_failure 'accepted absolute path' "$checker" "$paths" "$paths/outside" dir
ln -s "$paths/outside" "$paths/plans/linked"
ln -s "$paths/outside/state.json" "$paths/plans/example/plan.md"
ln -s "$paths/missing" "$paths/plans/example/integration.complete"
expect_failure 'accepted linked root' "$checker" "$paths/plans/linked" state.json file
expect_failure 'followed directory link' "$checker" "$paths" plans/linked/state.json file
expect_failure 'followed file link' "$checker" "$paths" plans/example/plan.md probe-file
expect_failure 'accepted dangling marker' "$checker" "$paths" plans/example/integration.complete new
[[ $(cat "$paths/outside/state.json") == keep && $(cat "$paths/plans/example/state.json") == state ]]

# Promotion commits only the feature spec, removes temporary spec, retains local plan, and is idempotent.
make_repo "명세 promotion"
feature_id=20260830-example
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
temporary_dir=$metadata_dir/plans/$feature_id
mkdir -p -- "$temporary_dir"
printf '# Durable feature spec\n' >"$temporary_dir/spec.md"
printf '# Local implementation plan\n' >"$temporary_dir/plan.md"
"$promoter" \
  --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" \
  --feature-id "$feature_id" >/dev/null
relative_spec=docs/dev-plans/specs/$feature_id/spec.md
assert_absent "$temporary_dir/spec.md"
grep -Fq '# Local implementation plan' "$temporary_dir/plan.md" ||
  fail 'promotion removed or changed the local plan'
grep -Fq '# Durable feature spec' "$case_root/$relative_spec" ||
  fail 'tracked spec content is missing'
[[ $(git -C "$case_root" log -1 --format=%s) == "docs(spec): add $feature_id" ]] ||
  fail 'promotion used the wrong commit message'
[[ $(git -C "$case_root" diff-tree --no-commit-id --name-only -r HEAD) == "$relative_spec" ]] ||
  fail 'promotion commit contains paths other than the spec'
[[ -z $(git -C "$case_root" status --porcelain --untracked-files=all) ]] ||
  fail 'promotion did not leave a clean worktree'
"$promoter" \
  --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" \
  --feature-id "$feature_id" >/dev/null

# Missing local plan, conflicting destination, symlink, or unrelated change preserves metadata.
make_repo missing-plan
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
temporary_dir=$metadata_dir/plans/$feature_id
mkdir -p -- "$temporary_dir"
printf 'temporary spec\n' >"$temporary_dir/spec.md"
expect_failure 'promoter accepted a missing local plan' \
  "$promoter" --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" --feature-id "$feature_id"
[[ -f "$temporary_dir/spec.md" ]] || fail 'missing-plan failure removed temporary spec'

make_repo destination-conflict
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
temporary_dir=$metadata_dir/plans/$feature_id
tracked_dir=$case_root/docs/dev-plans/specs/$feature_id
mkdir -p -- "$temporary_dir" "$tracked_dir"
printf 'temporary spec\n' >"$temporary_dir/spec.md"
printf 'local plan\n' >"$temporary_dir/plan.md"
printf 'different spec\n' >"$tracked_dir/spec.md"
expect_failure 'promoter overwrote a conflicting destination' \
  "$promoter" --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" --feature-id "$feature_id"
grep -Fq 'temporary spec' "$temporary_dir/spec.md" || fail 'conflict removed temporary spec'
grep -Fq 'local plan' "$temporary_dir/plan.md" || fail 'conflict removed local plan'
grep -Fq 'different spec' "$tracked_dir/spec.md" || fail 'conflict changed destination'

make_repo symlink-destination
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
temporary_dir=$metadata_dir/plans/$feature_id
tracked_dir=$case_root/docs/dev-plans/specs/$feature_id
mkdir -p -- "$temporary_dir" "$tracked_dir"
printf 'temporary spec\n' >"$temporary_dir/spec.md"
printf 'local plan\n' >"$temporary_dir/plan.md"
outside_spec=$test_root/outside-spec
printf 'outside\n' >"$outside_spec"
ln -s -- "$outside_spec" "$tracked_dir/spec.md"
expect_failure 'promoter followed a destination symlink' \
  "$promoter" --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" --feature-id "$feature_id"
grep -Fq 'outside' "$outside_spec" || fail 'symlink target was changed'
[[ -f "$temporary_dir/spec.md" && -f "$temporary_dir/plan.md" ]] ||
  fail 'symlink failure removed metadata'

make_repo unrelated-change
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
temporary_dir=$metadata_dir/plans/$feature_id
mkdir -p -- "$temporary_dir"
printf 'temporary spec\n' >"$temporary_dir/spec.md"
printf 'local plan\n' >"$temporary_dir/plan.md"
printf 'unrelated\n' >"$case_root/unrelated.txt"
expect_failure 'promoter accepted an unrelated worktree change' \
  "$promoter" --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" --feature-id "$feature_id"
[[ -f "$temporary_dir/spec.md" && -f "$temporary_dir/plan.md" ]] ||
  fail 'unrelated-change failure removed metadata'

make_repo metadata-symlink
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
mkdir -p -- "$metadata_dir/plans"
outside_metadata=$test_root/promotion-outside-metadata
mkdir -p -- "$outside_metadata"
printf 'temporary spec\n' >"$outside_metadata/spec.md"
printf 'local plan\n' >"$outside_metadata/plan.md"
ln -s -- "$outside_metadata" "$metadata_dir/plans/$feature_id"
expect_failure 'promoter followed a feature metadata symlink' \
  "$promoter" --metadata-dir "$metadata_dir" \
  --feature-worktree "$case_root" --feature-id "$feature_id"
[[ -f "$outside_metadata/spec.md" && -f "$outside_metadata/plan.md" ]] ||
  fail 'metadata symlink failure removed external artifacts'

make_integration_case() {
  local name=$1
  make_repo "$name"
  main_root=$case_root
  feature_root=$test_root/$name-feature
  git -C "$main_root" worktree add -qb "feature/$feature_id" "$feature_root"
  expected_main=$(git -C "$main_root" rev-parse HEAD)
  printf 'feature one\n' >>"$feature_root/README.md"
  git -C "$feature_root" add README.md
  git -C "$feature_root" commit -qm 'Implement first feature part'
  printf 'feature two\n' >"$feature_root/feature.txt"
  git -C "$feature_root" add feature.txt
  git -C "$feature_root" commit -qm 'Implement second feature part'
  expected_feature=$(git -C "$feature_root" rev-parse HEAD)
  feature_title='Example squash feature'
  squash_subject="$feature_title ($feature_id)"
  metadata_dir=$main_root/.git/dev-plan-workflow
  temporary_dir=$metadata_dir/plans/$feature_id
  mkdir -p -- "$temporary_dir"
  printf 'local plan\n' >"$temporary_dir/plan.md"
}

# Successful integration removes the local plan only after smoke passes.
make_integration_case integration-success
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke 'test -f README.md' >/dev/null
integrated_head=$(git -C "$main_root" rev-parse HEAD)
[[ "$integrated_head" != "$expected_feature" ]] ||
  fail 'successful integration reused feature HEAD instead of creating a squash commit'
[[ $(git -C "$main_root" rev-list --count "$expected_main..$integrated_head") == 1 ]] ||
  fail 'successful integration added more than one commit to main'
[[ $(git -C "$main_root" rev-list --parents -n 1 "$integrated_head") == \
   "$integrated_head $expected_main" ]] ||
  fail 'squash commit does not have validated main as its only parent'
[[ $(git -C "$main_root" rev-parse "$integrated_head^{tree}") == \
   $(git -C "$feature_root" rev-parse "$expected_feature^{tree}") ]] ||
  fail 'squash commit tree differs from validated feature tree'
[[ $(git -C "$main_root" log -1 --format=%s "$integrated_head") == "$squash_subject" ]] ||
  fail 'squash commit subject does not contain the feature title and ID'
[[ $(git -C "$feature_root" rev-parse HEAD) == "$expected_feature" ]] ||
  fail 'successful integration changed feature HEAD'
[[ $(git -C "$feature_root" rev-list --count "$expected_main..$expected_feature") == 2 ]] ||
  fail 'successful integration changed feature commit history'
assert_absent "$temporary_dir/plan.md"
assert_absent "$metadata_dir/integration.pending"
[[ -f "$temporary_dir/integration.complete" && ! -L "$temporary_dir/integration.complete" ]] ||
  fail 'successful integration did not retain a plain completion marker'
completion_values=()
while IFS= read -r field; do completion_values+=("$field"); done <"$temporary_dir/integration.complete"
[[ ${#completion_values[@]} == 6 && ${completion_values[0]} == "$expected_main" &&
   ${completion_values[1]} == "$expected_feature" &&
   ${completion_values[2]} == "$integrated_head" && ${completion_values[5]} == required ]] ||
  fail 'successful integration wrote an invalid completion marker'
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke 'test -f README.md' >/dev/null
rm -- "$temporary_dir/integration.complete"

# Smoke rollback restores main and preserves the local plan.
make_integration_case integration-rollback
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke 'false' >/dev/null
integration_status=$?
set -e
[[ $integration_status == 30 ]] || fail 'smoke rollback returned an unexpected status'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'smoke rollback did not restore main'
[[ -f "$temporary_dir/plan.md" ]] || fail 'smoke rollback removed the local plan'
assert_absent "$metadata_dir/integration.pending"
assert_absent "$temporary_dir/integration.complete"

# Concurrent feature changes during smoke are preserved while main is rolled back.
make_integration_case integration-feature-moved-during-smoke
printf -v change_feature_smoke 'git -C %q commit --allow-empty -qm %q' \
  "$feature_root" 'Concurrent feature change'
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke "$change_feature_smoke" >/dev/null
integration_status=$?
set -e
[[ $integration_status == 30 ]] || fail 'concurrent feature change returned an unexpected status'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'concurrent feature change did not roll main back'
[[ $(git -C "$feature_root" rev-parse HEAD) != "$expected_feature" ]] ||
  fail 'concurrent feature change was discarded'
[[ -f "$temporary_dir/plan.md" ]] || fail 'concurrent feature change removed the local plan'
assert_absent "$metadata_dir/integration.pending"
assert_absent "$temporary_dir/integration.complete"

# A new pending marker can resume smoke before main advances.
make_integration_case integration-pending-smoke
feature_tree=$(git -C "$feature_root" rev-parse "$expected_feature^{tree}")
squash_head=$(git -C "$main_root" commit-tree "$feature_tree" \
  -p "$expected_main" -m "$squash_subject")
printf '%s\n%s\n%s\n%s\n%s\n' \
  "$expected_main" "$expected_feature" "$squash_head" "$main_root" "$feature_root" \
  >"$metadata_dir/integration.pending"
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --recover-pending smoke \
  --smoke 'test -f feature.txt' >/dev/null
[[ $(git -C "$main_root" rev-parse HEAD) == "$squash_head" ]] ||
  fail 'pending smoke recovery did not advance main to the recorded squash commit'
assert_absent "$metadata_dir/integration.pending"
assert_absent "$temporary_dir/plan.md"
rm -- "$temporary_dir/integration.complete"

# A new pending marker can roll back before main advances without removing the local plan.
make_integration_case integration-pending-rollback
feature_tree=$(git -C "$feature_root" rev-parse "$expected_feature^{tree}")
squash_head=$(git -C "$main_root" commit-tree "$feature_tree" \
  -p "$expected_main" -m "$squash_subject")
printf '%s\n%s\n%s\n%s\n%s\n' \
  "$expected_main" "$expected_feature" "$squash_head" "$main_root" "$feature_root" \
  >"$metadata_dir/integration.pending"
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --recover-pending rollback >/dev/null
integration_status=$?
set -e
[[ $integration_status == 30 ]] || fail 'pending rollback returned an unexpected status'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'pending rollback changed main before integration'
[[ -f "$temporary_dir/plan.md" ]] || fail 'pending rollback removed the local plan'
assert_absent "$metadata_dir/integration.pending"

# Rollback before main advances does not require the unreferenced squash object to survive.
make_integration_case integration-pending-pruned-rollback
feature_tree=$(git -C "$feature_root" rev-parse "$expected_feature^{tree}")
squash_head=$(git -C "$main_root" commit-tree "$feature_tree" \
  -p "$expected_main" -m "$squash_subject")
printf '%s\n%s\n%s\n%s\n%s\n' \
  "$expected_main" "$expected_feature" "$squash_head" "$main_root" "$feature_root" \
  >"$metadata_dir/integration.pending"
git -C "$main_root" prune --expire now
if git -C "$main_root" cat-file -e "$squash_head^{commit}" 2>/dev/null; then
  fail 'prune retained the unreferenced squash commit used by the rollback test'
fi
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --recover-pending rollback >/dev/null
integration_status=$?
set -e
[[ $integration_status == 30 ]] || fail 'pruned pending rollback returned an unexpected status'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'pruned pending rollback changed main'
[[ -f "$temporary_dir/plan.md" ]] || fail 'pruned pending rollback removed the local plan'
assert_absent "$metadata_dir/integration.pending"

# Squash commit creation honors commit.gpgSign before recording pending integration metadata.
make_integration_case integration-signing-policy
git -C "$main_root" config commit.gpgSign true
git -C "$main_root" config gpg.program /bin/false
git -C "$main_root" config merge.verifySignatures true
signing_output=$test_root/integration-signing-policy.output
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke 'true' >"$signing_output" 2>&1
integration_status=$?
set -e
[[ $integration_status == 31 ]] || fail 'signing failure returned an unexpected status'
grep -Fq 'reason=squash-commit-failed' "$signing_output" ||
  fail 'integration did not apply commit.gpgSign while creating the squash commit'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'signing failure changed main'
[[ -f "$temporary_dir/plan.md" ]] || fail 'signing failure removed the local plan'
assert_absent "$metadata_dir/integration.pending"
assert_absent "$temporary_dir/integration.complete"

# Legacy four-field markers are rejected without changing main or metadata.
make_integration_case integration-legacy-pending
printf '%s\n%s\n%s\n%s\n' \
  "$expected_main" "$expected_feature" "$main_root" "$feature_root" \
  >"$metadata_dir/integration.pending"
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --recover-pending smoke \
  --smoke 'true' >/dev/null 2>&1
integration_status=$?
set -e
[[ $integration_status == 31 ]] || fail 'legacy pending marker returned an unexpected status'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'legacy pending marker changed main'
[[ -f "$temporary_dir/plan.md" && -f "$metadata_dir/integration.pending" ]] ||
  fail 'legacy pending marker changed integration metadata'
assert_absent "$metadata_dir/integration.lock"

make_integration_case integration-legacy-complete
git -C "$main_root" merge --ff-only "$expected_feature" >/dev/null
rm -- "$temporary_dir/plan.md"
printf '%s\n%s\n%s\n%s\n' \
  "$expected_main" "$expected_feature" "$main_root" "$feature_root" \
  >"$temporary_dir/integration.complete"
set +e
"$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke 'true' >/dev/null 2>&1
integration_status=$?
set -e
[[ $integration_status == 31 ]] || fail 'legacy completion marker returned an unexpected status'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_feature" ]] ||
  fail 'legacy completion marker changed main'
[[ -f "$temporary_dir/integration.complete" ]] ||
  fail 'legacy completion marker was removed'
assert_absent "$metadata_dir/integration.lock"

# A symlinked feature metadata directory cannot redirect local-plan access outside Git metadata.
make_integration_case integration-metadata-symlink
outside_metadata=$test_root/integration-outside-metadata
mv -- "$temporary_dir" "$outside_metadata"
ln -s -- "$outside_metadata" "$temporary_dir"
expect_failure 'integrator followed a feature metadata symlink' \
  "$integrator" \
  --metadata-dir "$metadata_dir" \
  --feature-id "$feature_id" \
  --main-worktree "$main_root" \
  --feature-worktree "$feature_root" \
  --expected-main "$expected_main" \
  --expected-feature "$expected_feature" \
  --feature-title "$feature_title" \
  --main-branch main \
  --smoke 'test -f README.md'
[[ -f "$outside_metadata/plan.md" ]] || fail 'symlink failure removed the external plan'
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'symlink failure changed main'

# Exercise explicit smoke omission through the same integration safety gates.
run_integration() {
  "$integrator" --metadata-dir "$metadata_dir" --feature-id "$feature_id" \
    --main-worktree "$main_root" --feature-worktree "$feature_root" \
    --expected-main "$expected_main" --expected-feature "$expected_feature" \
    --feature-title "$feature_title" --main-branch main "$@"
}

expect_status() {
  local expected=$1 actual=0
  shift
  "$@" >"$test_root/integration.output" 2>&1 || actual=$?
  [[ $actual == "$expected" ]] || {
    cat "$test_root/integration.output" >&2
    fail "expected status $expected, got $actual"
  }
}

prepare_pending() {
  local policy=$1
  local tree
  tree=$(git -C "$feature_root" rev-parse "$expected_feature^{tree}")
  squash_head=$(git -C "$main_root" commit-tree "$tree" -p "$expected_main" -m "$squash_subject")
  printf '%s\n' "$expected_main" "$expected_feature" "$squash_head" \
    "$main_root" "$feature_root" >"$metadata_dir/integration.pending"
  if [[ "$policy" != legacy ]]; then
    printf '%s\n' "$policy" >>"$metadata_dir/integration.pending"
  fi
}

make_integration_case integration-skip
expect_status 64 run_integration
expect_status 64 run_integration --skip-smoke --smoke true
expect_status 64 run_integration --recover-pending smoke --skip-smoke
assert_absent "$metadata_dir/integration.pending"
assert_absent "$metadata_dir/integration.lock"
expect_status 0 run_integration --skip-smoke
grep -Fq 'smoke_count=0 smoke_status=skipped' "$test_root/integration.output" ||
  fail 'skipped smoke was reported as executed'
integrated_head=$(git -C "$main_root" rev-parse HEAD)
[[ $(git -C "$main_root" rev-list --parents -n 1 "$integrated_head") == \
   "$integrated_head $expected_main" ]] || fail 'skipped smoke did not create a single squash'
[[ $(git -C "$main_root" rev-parse HEAD^{tree}) == \
   $(git -C "$feature_root" rev-parse HEAD^{tree}) ]] || fail 'skipped smoke changed feature tree'
[[ $(git -C "$feature_root" rev-parse HEAD) == "$expected_feature" ]] ||
  fail 'skipped smoke changed feature HEAD'
assert_absent "$temporary_dir/plan.md"
assert_absent "$metadata_dir/integration.pending"
completed=()
while IFS= read -r field; do completed+=("$field"); done <"$temporary_dir/integration.complete"
[[ ${#completed[@]} == 6 && ${completed[5]} == skipped ]] ||
  fail 'skipped smoke did not persist its policy'
expect_status 31 run_integration --smoke true
expect_status 0 run_integration --skip-smoke
grep -Fq 'smoke_count=0 smoke_status=skipped recovered=true' "$test_root/integration.output" ||
  fail 'skipped completion recovery lost the smoke result'

# Both recovery names finish required smoke; only finish handles skipped smoke.
# Legacy five-field pending markers remain required and completion can be retried without reruns.
for policy in skipped required legacy; do
  for phase in before-advance after-advance after-complete after-plan-cleanup; do
    make_integration_case "integration-recover-$policy-$phase"
    prepare_pending "$policy"
    if [[ "$phase" != before-advance ]]; then
      git -C "$main_root" merge --ff-only "$squash_head" >/dev/null
    fi
    if [[ "$phase" == after-complete || "$phase" == after-plan-cleanup ]]; then
      cp "$metadata_dir/integration.pending" "$temporary_dir/integration.complete"
    fi
    if [[ "$phase" == after-plan-cleanup ]]; then
      rm "$temporary_dir/plan.md"
    fi
    smoke_args=(--smoke 'test -f feature.txt')
    expected_smoke_status=passed
    if [[ "$policy" == skipped ]]; then
      smoke_args=(--skip-smoke)
      expected_smoke_status=skipped
    elif [[ -f "$temporary_dir/integration.complete" ]]; then
      # This would fail if a completed smoke were accidentally rerun.
      smoke_args=(--smoke false)
    fi
    expect_status 0 run_integration --recover-pending finish "${smoke_args[@]}"
    [[ $(git -C "$main_root" rev-parse HEAD) == "$squash_head" ]] ||
      fail 'recovery did not use the recorded squash'
    grep -Fq "smoke_status=$expected_smoke_status" "$test_root/integration.output" ||
      fail 'recovery reported the wrong smoke status'
    assert_absent "$temporary_dir/plan.md"
    assert_absent "$metadata_dir/integration.pending"
    expect_status 0 run_integration "${smoke_args[@]}"
  done
done

# Policy mismatch and malformed markers leave refs and all metadata untouched, even before locking.
for policy in required legacy skipped invalid; do
  for kind in pending complete; do
    make_integration_case "integration-mismatch-$policy-$kind"
    prepare_pending "$policy"
    marker=$metadata_dir/integration.pending
    if [[ "$kind" == complete ]]; then
      git -C "$main_root" merge --ff-only "$squash_head" >/dev/null
      mv "$marker" "$temporary_dir/integration.complete"
      marker=$temporary_dir/integration.complete
    fi
    cp "$marker" "$test_root/marker-before"
    before_head=$(git -C "$main_root" rev-parse HEAD)
    smoke_args=(--skip-smoke)
    [[ "$policy" != skipped ]] || smoke_args=(--smoke true)
    expect_status 31 run_integration --recover-pending finish "${smoke_args[@]}"
    cmp "$marker" "$test_root/marker-before" || fail 'mismatch changed the marker'
    [[ $(git -C "$main_root" rev-parse HEAD) == "$before_head" ]] || fail 'mismatch moved main'
    [[ -f "$temporary_dir/plan.md" ]] || fail 'mismatch removed local plan'
    assert_absent "$metadata_dir/integration.lock"
  done
done

# Skipped pending integration still supports rollback without smoke options.
make_integration_case integration-skip-rollback
prepare_pending skipped
git -C "$main_root" merge --ff-only "$squash_head" >/dev/null
expect_status 30 run_integration --recover-pending rollback
[[ $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] || fail 'skip rollback moved main'
[[ -f "$temporary_dir/plan.md" ]] || fail 'skip rollback removed the local plan'
assert_absent "$metadata_dir/integration.pending"

for condition in dirty-main dirty-feature stale-main stale-feature signing symlink; do
  make_integration_case "integration-skip-$condition"
  expected_status=22
  case "$condition" in
    dirty-main) printf 'untracked\n' >"$main_root/untracked.txt" ;;
    dirty-feature) printf 'dirty\n' >>"$feature_root/README.md" ;;
    stale-main)
      git -C "$main_root" commit --allow-empty -qm 'Concurrent main change'
      expected_status=20 ;;
    stale-feature) git -C "$feature_root" commit --allow-empty -qm 'Concurrent feature change' ;;
    signing)
      git -C "$main_root" config commit.gpgSign true
      git -C "$main_root" config gpg.program /bin/false
      expected_status=31 ;;
    symlink)
      outside_metadata=$test_root/skip-outside-metadata
      mv "$temporary_dir" "$outside_metadata"
      ln -s "$outside_metadata" "$temporary_dir" ;;
  esac
  before_head=$(git -C "$main_root" rev-parse HEAD)
  before_feature=$(git -C "$feature_root" rev-parse HEAD)
  expect_status "$expected_status" run_integration --skip-smoke
  [[ $(git -C "$main_root" rev-parse HEAD) == "$before_head" ]] || fail 'skip failure moved main'
  [[ $(git -C "$feature_root" rev-parse HEAD) == "$before_feature" ]] || fail 'skip failure moved feature'
  [[ -f "$temporary_dir/plan.md" ]] || fail 'skip failure removed local plan'
  assert_absent "$metadata_dir/integration.pending"
  assert_absent "$temporary_dir/integration.complete"
done

make_integration_case integration-crlf
prepare_pending required
perl -pe 's/\n/\r\n/ unless eof; s/\n// if eof' "$metadata_dir/integration.pending" >"$test_root/crlf"
mv "$test_root/crlf" "$metadata_dir/integration.pending"
expect_status 0 run_integration --recover-pending finish --smoke true

# Killing the owning process must release the lock without removing its inode.
make_integration_case lock-recovery
(
  source "$(dirname "$integrator")/workflow-lock.sh"
  acquire_file_lock "$metadata_dir/integration.lock"
  touch "$test_root/locked"
  exec sleep 20
) &
holder=$!
for ((attempt=0; attempt<100; attempt++)); do
  [[ ! -e "$test_root/locked" ]] || break
  sleep 0.05
done
[[ -e "$test_root/locked" ]] || fail 'lock holder failed'
run_integration --skip-smoke >"$test_root/waiter" 2>&1 &
waiter=$!
sleep 0.5
kill -0 "$waiter" || fail 'integration did not wait for the lock'
touch "$main_root/change"
kill -KILL "$holder"
wait "$holder" 2>/dev/null || true
result=0
wait "$waiter" || result=$?
[[ "$result" == 22 && $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
  fail 'integration did not recheck the locked worktree'
rm "$main_root/change"
expect_status 0 run_integration --skip-smoke

# Simulate replacement after open but before lock acquisition returns.
mkdir "$test_root/lock-tools"
cat > "$test_root/lock-tools/flock" <<'LOCK'
#!/usr/bin/env bash
set -eu
perl -MFcntl=:flock -e 'open(my $lock, ">&=9") and flock($lock, LOCK_EX) or die $!'
if [[ "$replacement" == inode ]]; then
  mv "$workflow/integration.lock" "$workflow/old.lock"
  touch "$workflow/integration.lock"
else
  mv "$workflow" "$workflow.saved"
  ln -s "$workflow.saved" "$workflow"
fi
LOCK
chmod +x "$test_root/lock-tools/flock"
for kind in inode link; do
  make_integration_case "replaced-$kind"
  PATH="$test_root/lock-tools:$PATH" workflow="$metadata_dir" replacement="$kind" \
    expect_status 22 run_integration --skip-smoke
  [[ -f "$temporary_dir/plan.md" && $(git -C "$main_root" rev-parse HEAD) == "$expected_main" ]] ||
    fail 'replaced lock or metadata root affected the plan or main'
  assert_absent "$metadata_dir/integration.pending"
done

make_repo crlf-spec
git -C "$case_root" config core.autocrlf input
git -C "$case_root" switch -qc "feature/$feature_id"
metadata_dir=$case_root/.git/dev-plan-workflow
temporary_dir=$metadata_dir/plans/$feature_id
mkdir -p "$temporary_dir"
printf 'one\r\ntwo\r\n' > "$temporary_dir/spec.md"
touch "$temporary_dir/plan.md"
"$promoter" --metadata-dir "$metadata_dir" --feature-worktree "$case_root" --feature-id "$feature_id"
assert_absent "$temporary_dir/spec.md"
[[ $(git -C "$case_root" show "HEAD:$relative_spec") == $'one\ntwo' ]] || fail 'wrong normalized spec'

printf 'All dev plan workflow tests passed.\n'
