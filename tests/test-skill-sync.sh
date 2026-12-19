#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
test_root=$(mktemp -d "${TMPDIR:-/tmp}/dev plan workflow skill sync tests.XXXXXX")

cleanup() {
  case $test_root in
    "${TMPDIR:-/tmp}"/'dev plan workflow skill sync tests.'*) rm -rf -- "$test_root" ;;
    *) printf 'Refusing unsafe test cleanup: %s\n' "$test_root" >&2 ;;
  esac
}
trap cleanup EXIT

make_case() {
  local name=$1
  case_root=$test_root/$name
  mkdir -p -- "$case_root/scripts"
  cp -a -- "$repo_root/skills" "$repo_root/skills-ko" "$case_root/"
  cp -a -- \
    "$repo_root/scripts/skill-sync-common.sh" \
    "$repo_root/scripts/check-skill-sync.sh" \
    "$repo_root/scripts/record-skill-sync.sh" \
    "$case_root/scripts/"
  git -C "$case_root" init -q
  git -C "$case_root" config user.name 'Skill Sync Test'
  git -C "$case_root" config user.email 'skill-sync-test@example.invalid'
  git -C "$case_root" add .
  git -C "$case_root" commit -qm 'Record synchronization baseline'
}

expect_failure() {
  local description=$1
  shift
  if "$@" >/dev/null 2>&1; then
    fail "$description"
  fi
}

assert_contains() {
  local file=$1 expected=$2
  grep -Fq -- "$expected" "$file" || fail "missing expected text in $file: $expected"
}

assert_absent() {
  local root=$1 unexpected=$2
  if grep -RFq -- "$unexpected" "$root"; then
    fail "unexpected legacy text under $root: $unexpected"
  fi
}

assert_path_absent() {
  [[ ! -e "$1" && ! -L "$1" ]] || fail "unexpected legacy path: $1"
}

# Repository guidance selects the authoritative side per modified pair without a fixed language.
assert_contains "$repo_root/AGENTS.md" \
  '`skills-ko/<skill>/SKILL.md` and `skills/<skill>/SKILL.md` are Korean and English counterparts with the same meaning and strength. Neither language is a fixed source.'
assert_contains "$repo_root/AGENTS.md" \
  'A normal modification candidate is a file with exactly ` M`, `M `, or `MM` status.'
assert_contains "$repo_root/AGENTS.md" \
  'If only one file is a candidate, use it as the source; if both are candidates, use the file with the newer mtime as the source.'
assert_contains "$repo_root/AGENTS.md" \
  'If the mtimes are equal or either file has an `A`, `D`, `R`, `U`, untracked, or other non-`M` change,'
assert_contains "$repo_root/AGENTS.md" \
  'Do not select it again even if mtime or Git status changes after saving the counterpart;'
assert_contains "$repo_root/README-ko.md" \
  '어느 언어도 고정 편집 원본은 아니다.'
assert_contains "$repo_root/README.md" \
  'Neither language is a fixed editing source.'
assert_contains "$repo_root/README-ko.md" \
  "stat -c '%y %n' -- skills-ko/<skill>/SKILL.md skills/<skill>/SKILL.md"
assert_contains "$repo_root/README.md" \
  "stat -c '%y %n' -- skills-ko/<skill>/SKILL.md skills/<skill>/SKILL.md"
assert_contains "$repo_root/README-ko.md" \
  '기록 명령은 번역하거나 원본을 선정하지 않는다.'
assert_contains "$repo_root/README.md" \
  'The recording command does not translate or select a source.'
assert_absent "$repo_root/AGENTS.md" \
  '`skills-ko/<skill>/SKILL.md` is the Korean canonical source that defines skill behavior.'
assert_absent "$repo_root/AGENTS.md" 'Korean source'
assert_absent "$repo_root/README-ko.md" \
  '`skills-ko/`의 `SKILL.md`가 편집 기준인 한글 원본이고'
assert_absent "$repo_root/README-ko.md" \
  '스킬의 행동을 수정할 때는 먼저 `skills-ko/<skill>/SKILL.md`에 의도를 한국어로'
assert_absent "$repo_root/README-ko.md" '한글 원본'

# Planning infers a clear feature type and only asks between the two supported types when unclear.
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  '유형이 명확하면 직접 선택하고 짧게 알린 뒤 해당 인터뷰로 진행하세요.'
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  '조사 후에도 불명확할 때만 `standard`와 `goal-loop` 중 하나를 선택하게 하세요.'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" \
  'When the type is clear, select it directly'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" \
  'Only when it remains unclear after exploration, require a choice between `standard` and `goal-loop`.'
assert_absent "$repo_root/skills-ko/create-dev-plan" '`other`'
assert_absent "$repo_root/skills/create-dev-plan" '`other`'

# New plans expose independent validation policies; smoke keeps its one-minute default.
for language_dir in skills skills-ko; do
  for skill in create-dev-plan save-dev-plan; do
    assert_contains "$repo_root/$language_dir/$skill/SKILL.md" 'eval_required: true'
    assert_contains "$repo_root/$language_dir/$skill/SKILL.md" 'smoke_required: true'
    assert_contains "$repo_root/$language_dir/$skill/SKILL.md" 'smoke_threshold_seconds: 60'
  done
  assert_contains "$repo_root/$language_dir/save-dev-plan/SKILL.md" '"eval_required": true'
  assert_contains "$repo_root/$language_dir/save-dev-plan/SKILL.md" '"smoke_required": true'
  assert_contains "$repo_root/$language_dir/implement-dev-plan/SKILL.md" '--skip-smoke'
  assert_contains "$repo_root/$language_dir/implement-dev-plan/SKILL.md" '--recover-pending finish'
done
assert_absent "$repo_root/skills/create-dev-plan" 'Plan only. Do not write files'
assert_absent "$repo_root/skills/implement-dev-plan" 'Include every eval within the threshold as automatic smoke.'

# Current spec follows the feature-spec prose language only when current intent changes.
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  '전체 서술 언어를 tracked feature spec의 주된 서술 언어와 맞추도록 계획하세요.'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" \
  'make the prose language of the entire current spec, including retained content, match'
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  'feature spec과 current spec의 언어가 달라도 번역하지 말고'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'do not translate current spec even when its language differs'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '일부만 번역한 혼합 언어 문서를 만들거나'
assert_contains "$repo_root/README-ko.md" \
  '문서 전체의 서술 언어를 feature'
assert_contains "$repo_root/README.md" \
  'align the prose language of the entire document with the'
assert_contains "$repo_root/docs/dev-plans/current-spec.md" '# 현재 개발 의도'
assert_absent "$repo_root/docs/dev-plans/current-spec.md" '# Current Development Intent'

# Independent review uses a complete embedded contract without an optional skill dependency.
assert_absent "$repo_root/skills-ko/implement-dev-plan" '$review-agent'
assert_absent "$repo_root/skills/implement-dev-plan" '$review-agent'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '전체 diff와 모든 changed path 주변 코드'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '이번 변경이 만들었고'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'inspect the complete diff from merge-base through feature HEAD'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'was introduced by this change'

# One review source and one handoff contract across both languages and all three skills.
for language_dir in skills skills-ko; do
  create="$repo_root/$language_dir/create-dev-plan/SKILL.md"
  save="$repo_root/$language_dir/save-dev-plan/SKILL.md"
  implement="$repo_root/$language_dir/implement-dev-plan/SKILL.md"
  for file in "$create" "$save" "$implement"; do
    assert_contains "$file" '`@Plan`'
    assert_contains "$file" '`done`'
    if grep -Ei '((Plan|Default)[ -](mode|모드)|Implement this plan)' "$file"; then
      fail "obsolete host approval flow in $file"
    fi
    handoff=$(awk '/^execution_handoff:$/ { printing = 1 }
      printing && $0 !~ /^(execution_handoff:|  )/ { printing = 0 }
      printing { print }' "$file")
    [[ "$handoff" == 'execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan' ]] || fail "incompatible handoff in $file"
  done
  # Only the planning entry is changing. Explicit user retries and save-only calls remain valid.
  entry=$(awk '/^## / { if (++section == 2) exit } section == 1' "$create")
  if grep -Ei 'invoke `@Plan`|direct invocation|host supports it|호스트가 지원|직접 호출|한 번 호출' <<<"$entry"; then
    fail "obsolete automatic plugin invocation in $create"
  fi
  if [[ "$language_dir" == skills ]]; then
    reuse='including a simultaneous mention'
    load='Otherwise, automatically load the instructions for the enabled official `plan:plan`'
  else
    reuse='이미 진행 중이거나 함께 호출됐으면'
    load='그 외에는 활성화된 공식 `plan:plan` 지침을 자동으로 불러오세요'
  fi
  [[ "$entry" == *"$reuse"*"$load"* ]] || fail "missing Plan reuse or instruction loading in $create"
  for marker in 'plan:plan' 'skills/list' 'codex plugin list --json' 'SKILL.md'; do
    assert_contains "$create" "$marker"
  done
  for marker in 'Tracked Feature Spec' 'Local Implementation Plan' 'Page' 'Markdown' 'YAML'; do
    assert_contains "$create" "$marker"
    assert_contains "$save" "$marker"
  done
done
assert_absent "$repo_root/skills/create-dev-plan/agents/openai.yaml" '@Plan'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" 'without another prompt'
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" '추가 입력 없이'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" 'Do not save a draft.'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" '초안은 저장하지 마세요.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" 'reread the same Page and relevant comments'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" '같은 Page와 관련 댓글'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" 'explicitly requested it in their own words'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" '구현을 직접 명확히 요청'
assert_contains "$repo_root/docs/dev-plans/current-spec.md" '`@Plan`'
assert_contains "$repo_root/docs/dev-plans/current-spec.md" '`plan:plan`'

# Plan handoff saves and then implements; direct saves remain save-only.
assert_path_absent "$repo_root/skills-ko/plan-run-feature"
assert_path_absent "$repo_root/skills/plan-run-feature"
for old_name in plan-feature save-approved-plan run-feature; do
  assert_path_absent "$repo_root/skills-ko/$old_name"
  assert_path_absent "$repo_root/skills/$old_name"
  assert_absent "$repo_root/skills-ko" "\$$old_name"
  assert_absent "$repo_root/skills" "\$$old_name"
done
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  'skill: save-dev-plan'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" \
  'continuation: implement-dev-plan'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '명시적인 `$save-dev-plan` 호출은 저장 전용입니다.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'An explicit `$save-dev-plan` invocation is save-only.'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '`../implement-dev-plan/SKILL.md`를 읽고'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'For a `continuation: implement-dev-plan` handoff, before writing files, read `../implement-dev-plan/SKILL.md`'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '`continuation: save-only`가 있으면 이전 형식의 저장 전용 handoff로 계속 허용하되'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  '`continuation: save-only`, continue to allow it as a legacy save-only handoff'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  'sibling `$implement-dev-plan` 계약을 delegated invocation으로 즉시 적용하세요.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'immediately apply the sibling `$implement-dev-plan` contract as a delegated invocation'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '저장 성공 보고 유무와 관계없이 확정 계획의 제안 ID, 그 ID의 기존 숫자 suffix metadata'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'regardless of whether save success was reported, inspect the finalized plan'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '이 확정 계획에 대해 같은 대화에서 이전에 저장했다고 보고한 ID만 조사하세요.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'only IDs reported as saved for this finalized plan earlier in the same conversation.'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '후보를 읽기 전에 절대 Git 공용 metadata부터 후보 directory까지의 모든 경로 구성요소와 후보 artifact가 plain인지'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'Before reading a candidate, require every path component from the absolute Git common metadata directory'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  'symbolic link나 plain이 아닌 경로는 따라 읽지 말고 unsafe conflict로 무변경 중단하세요.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'Do not follow a symbolic link or other non-plain path; stop without changes as an unsafe conflict.'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '일치하는 완성 destination이 정확히 하나이면 기존 ID를 재사용하세요.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'when exactly one complete destination has a state whose ID and paths'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '저장 단계 자체에서는 main worktree, branch와 index를 변경하거나'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'During the save stage itself, do not modify the main worktree'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '다음 중 하나일 때만 실행하세요.'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'Run only when either condition is true:'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '`$save-dev-plan`이 그 계획을 새로 저장했거나 기존 저장물과 동일함을 검증한 직후'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  '`$save-dev-plan` delegated execution with the resolved ID immediately after newly saving that plan'
assert_absent "$repo_root/skills-ko/create-dev-plan" \
  'continuation: save-only'
assert_absent "$repo_root/skills/create-dev-plan" \
  'continuation: save-only'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '모든 feature-ID-bearing 필드와 경로를 일관되게 갱신합니다.'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'update every feature-ID-bearing field and path consistently.'
assert_contains "$repo_root/skills/save-dev-plan/agents/openai.yaml" \
  'allow_implicit_invocation: true'
assert_contains "$repo_root/skills/create-dev-plan/agents/openai.yaml" \
  'Create a plan with an implementation handoff'
assert_contains "$repo_root/skills/save-dev-plan/agents/openai.yaml" \
  'Persist plans and continue approved handoffs'
for skill in create-dev-plan implement-dev-plan; do
  assert_contains "$repo_root/skills/$skill/agents/openai.yaml" \
    'allow_implicit_invocation: false'
done
assert_absent "$repo_root/skills-ko/create-dev-plan" '$plan-run-feature'
assert_absent "$repo_root/skills/create-dev-plan" '$plan-run-feature'
assert_absent "$repo_root/skills-ko/save-dev-plan" '$plan-run-feature'
assert_absent "$repo_root/skills/save-dev-plan" '$plan-run-feature'
assert_absent "$repo_root/skills-ko/implement-dev-plan" '$plan-run-feature'
assert_absent "$repo_root/skills/implement-dev-plan" '$plan-run-feature'

# Durable specs are promoted while local plans remain in Git metadata.
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  'spec_path: docs/dev-plans/specs/<id>/spec.md'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" \
  'current_spec_path: docs/dev-plans/current-spec.md'
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  '`Tracked Feature Spec`: 요약, 요구사항과 비범위'
assert_contains "$repo_root/skills-ko/create-dev-plan/SKILL.md" \
  '`Local Implementation Plan`: 구현 접근법, 작업 순서'
assert_contains "$repo_root/skills/create-dev-plan/SKILL.md" \
  'Include a localized `User Decisions` section in every tracked spec.'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '"schema_version": 2'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  'atomically rename the staging directory to the destination'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '`docs(spec): add <id>` commit'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'creates commit `docs(spec): add <id>`'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  'scripts/promote-spec.sh'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'scripts/promote-spec.sh'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  'helper는 `integration.complete` marker를 원자적으로 기록한 뒤 local plan'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'atomically records `integration.complete`, removes local plan and the pending marker'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  'state에 `integrated_main_sha`를 포함해 원자적으로 갱신한 뒤에만'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'atomically update state including `integrated_main_sha` and only then remove'
assert_contains "$repo_root/skills-ko/save-dev-plan/SKILL.md" \
  '"integrated_main_sha": null'
assert_contains "$repo_root/skills/save-dev-plan/SKILL.md" \
  '"integrated_main_sha": null'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '제목이 `<state-title> (<id>)`인 squash commit'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'whose subject is `<state-title> (<id>)`'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '기존 4필드나 잘못된 방식은 어느 ref나 metadata도 변경하지 않고'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'A legacy four-field marker or invalid mode stops as `recovery-required`'
assert_contains "$repo_root/skills-ko/implement-dev-plan/SKILL.md" \
  '`commit.gpgSign=true`이면 squash commit도 서명하며'
assert_contains "$repo_root/skills/implement-dev-plan/SKILL.md" \
  'When `commit.gpgSign=true`, it also signs the squash commit'

# The canonical installation namespace is renamed without legacy aliases.
assert_contains "$repo_root/scripts/global-skills-common.sh" \
  'DEV_PLAN_WORKFLOW_TARGET_ROOT'
assert_contains "$repo_root/scripts/global-skills-common.sh" \
  '$target_parent/skill-backups/dev-plan-workflow'
assert_contains "$repo_root/scripts/global-skills-common.sh" \
  '.dev-plan-workflow-backup'
assert_contains "$repo_root/scripts/global-skills-common.sh" \
  'legacy FEATURE_WORKFLOW_* variables are unsupported; use DEV_PLAN_WORKFLOW_*'
assert_absent "$repo_root/scripts" '.feature-workflow-'

[[ -x "$repo_root/skills/implement-dev-plan/scripts/promote-spec.sh" ]] ||
  fail 'spec promotion helper is not executable'

# A valid repository can record and verify a complete synchronization state.
make_case valid
"$case_root/scripts/record-skill-sync.sh" >/dev/null
"$case_root/scripts/check-skill-sync.sh" >/dev/null

# A change to either side makes the recorded pair stale.
make_case stale-korean
cp -- "$case_root/skills-ko/.sync-state.sha256" "$case_root/state-before"
printf '\n한글 원본 변경\n' >>"$case_root/skills-ko/create-dev-plan/SKILL.md"
expect_failure 'checker accepted a one-sided Korean change' \
  "$case_root/scripts/check-skill-sync.sh"
expect_failure 'recorder accepted a one-sided Korean change' \
  "$case_root/scripts/record-skill-sync.sh"
cmp -s -- "$case_root/state-before" "$case_root/skills-ko/.sync-state.sha256" ||
  fail 'one-sided Korean record changed the synchronization state'

make_case stale-english
cp -- "$case_root/skills-ko/.sync-state.sha256" "$case_root/state-before"
printf '\nEnglish installed change\n' >>"$case_root/skills/create-dev-plan/SKILL.md"
expect_failure 'checker accepted a one-sided English change' \
  "$case_root/scripts/check-skill-sync.sh"
expect_failure 'recorder accepted a one-sided English change' \
  "$case_root/scripts/record-skill-sync.sh"
cmp -s -- "$case_root/state-before" "$case_root/skills-ko/.sync-state.sha256" ||
  fail 'one-sided English record changed the synchronization state'

# A modified state file cannot make a one-sided source change look paired.
make_case modified-state
printf -v invalid_hash '%064d' 0
sed -i "1s/^[0-9a-f]\{64\}/$invalid_hash/" \
  "$case_root/skills-ko/.sync-state.sha256"
printf '\n한글 원본 변경\n' >>"$case_root/skills-ko/create-dev-plan/SKILL.md"
cp -- "$case_root/skills-ko/.sync-state.sha256" "$case_root/state-before"
expect_failure 'recorder trusted synchronization state that differs from HEAD' \
  "$case_root/scripts/record-skill-sync.sh"
cmp -s -- "$case_root/state-before" "$case_root/skills-ko/.sync-state.sha256" ||
  fail 'record overwrote synchronization state that differs from HEAD'

# A paired change can be recorded and then passes verification.
make_case paired-change
printf '\n한글 동기화 변경\n' >>"$case_root/skills-ko/create-dev-plan/SKILL.md"
printf '\nSynchronized English change\n' >>"$case_root/skills/create-dev-plan/SKILL.md"
"$case_root/scripts/record-skill-sync.sh" >/dev/null
"$case_root/scripts/check-skill-sync.sh" >/dev/null

# Missing and additional counterparts are rejected before checksums are recorded.
make_case missing-counterpart
rm -- "$case_root/skills-ko/implement-dev-plan/SKILL.md"
expect_failure 'recorder accepted a missing Korean SKILL.md' \
  "$case_root/scripts/record-skill-sync.sh"

make_case extra-counterpart
mkdir -p -- "$case_root/skills-ko/extra-skill"
cp -- "$case_root/skills-ko/create-dev-plan/SKILL.md" \
  "$case_root/skills-ko/extra-skill/SKILL.md"
expect_failure 'recorder accepted an additional Korean skill' \
  "$case_root/scripts/record-skill-sync.sh"

# Directory names and frontmatter names must remain identical.
make_case mismatched-name
sed -i 's/^name: create-dev-plan$/name: renamed-feature/' \
  "$case_root/skills-ko/create-dev-plan/SKILL.md"
expect_failure 'recorder accepted a mismatched Korean frontmatter name' \
  "$case_root/scripts/record-skill-sync.sh"

# The English installation tree cannot contain non-ASCII text, and a failed record is non-mutating.
make_case non-ascii-english
cp -- "$case_root/skills-ko/.sync-state.sha256" "$case_root/state-before"
printf '\n한글 유입\n' >>"$case_root/skills/save-dev-plan/SKILL.md"
expect_failure 'recorder accepted non-ASCII installed content' \
  "$case_root/scripts/record-skill-sync.sh"
cmp -s -- "$case_root/state-before" "$case_root/skills-ko/.sync-state.sha256" ||
  fail 'failed record changed the synchronization state'

# Every Korean source must contain actual Hangul prose.
make_case english-only-korean-source
cp -- "$case_root/skills/create-dev-plan/SKILL.md" \
  "$case_root/skills-ko/create-dev-plan/SKILL.md"
expect_failure 'recorder accepted an English-only Korean source' \
  "$case_root/scripts/record-skill-sync.sh"

# Missing state cannot be recreated from unverified current content.
make_case missing-state
rm -- "$case_root/skills-ko/.sync-state.sha256"
expect_failure 'recorder accepted missing synchronization state' \
  "$case_root/scripts/record-skill-sync.sh"
expect_failure 'recorder accepted an unsupported initialization flag' \
  "$case_root/scripts/record-skill-sync.sh" --initialize
expect_failure 'checker accepted missing synchronization state' \
  "$case_root/scripts/check-skill-sync.sh"

printf 'All skill synchronization tests passed.\n'
