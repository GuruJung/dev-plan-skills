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

assert_contains "$repo_root/README-ko.md" \
  '문서 전체의 서술 언어를 feature'
assert_contains "$repo_root/README.md" \
  'align the prose language of the entire document with the'
assert_contains "$repo_root/docs/dev-plans/current-spec.md" '# 현재 개발 의도'
assert_absent "$repo_root/docs/dev-plans/current-spec.md" '# Current Development Intent'

# Check the shared interface instead of requiring complete translated sentences.
for language_dir in skills skills-ko; do
  create="$repo_root/$language_dir/create-dev-plan/SKILL.md"
  save="$repo_root/$language_dir/save-dev-plan/SKILL.md"
  implement="$repo_root/$language_dir/implement-dev-plan/SKILL.md"
  for file in "$create" "$save" "$implement"; do
    assert_contains "$file" '`@Plan`'
    assert_contains "$file" '`done`'
    assert_contains "$file" 'goal-loop'
    assert_absent "$file" 'continuation: save-only'
    assert_absent "$file" '$plan-run-feature'
    if grep -Ei '((Plan|Default)[ -](mode|모드)|Implement this plan|Git Bash|WSL|reparse point|junction)' "$file"; then
      fail "obsolete host or helper detail in $file"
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

  # The same fields pass from the brief to the two standalone documents.
  for marker in 'feature_id: <id>' 'feature_type: <standard-or-goal-loop>' 'base_branch: main' \
    'spec_path: docs/dev-plans/specs/<id>/spec.md' 'current_spec_path: docs/dev-plans/current-spec.md' \
    'plan_path: <git-common-dir>/dev-plan-workflow/plans/<id>/plan.md' \
    'Tracked Feature Spec' 'Local Implementation Plan' 'Current Spec Impact' 'Goal Contract' \
    'Page' 'Markdown' 'YAML'; do
    assert_contains "$create" "$marker"
    assert_contains "$save" "$marker"
  done
  for marker in 'plan:plan' 'skills/list' 'codex plugin list --json' 'SKILL.md' '4,000'; do
    assert_contains "$create" "$marker"
  done
  assert_absent "$create" '`other`'
  assert_absent "$implement" '$review-agent'
  for file in "$create" "$implement"; do
    for marker in 'No change' 'Current Spec Impact' 'AGENTS.md' 'standard'; do
      assert_contains "$file" "$marker"
    done
  done
  for file in "$save" "$implement"; do
    for marker in 'scripts/check-path.sh ROOT RELATIVE MODE' 'scripts/check-path.ps1 ROOT RELATIVE MODE' \
      'probe-file' 'probe-dir' 'integration.complete' 'state.json' 'plan.md' 'spec.md'; do
      assert_contains "$file" "$marker"
    done
  done
  for marker in '../implement-dev-plan/SKILL.md' 'name: implement-dev-plan' \
    '"schema_version": 2' '"integrated_main_sha": null' '"status": "planned"' '"native_status": "not-started"'; do
    assert_contains "$save" "$marker"
  done
  for marker in '../save-dev-plan/scripts/check-path.' 'scripts/promote-spec.sh' 'scripts/promote-spec.ps1' \
    'scripts/integrate-feature.sh' 'scripts/integrate-feature.ps1' 'integration.pending' 'integration-ready' \
    'integrated_main_sha' 'validated_feature_head' 'validated_main_sha' 'recovery-required' \
    'fork_turns="none"' '$implement-dev-plan <id>' \
    'eval-results.json' 'review.md' 'P0-P2' 'merge-base' '--recover-pending finish' '--recover-pending rollback'; do
    assert_contains "$implement" "$marker"
  done

  entry=$(awk '/^## / { if (++section == 2) exit } section == 1' "$create")
  if grep -Ei 'invoke `@Plan`|direct invocation|host supports it|호스트가 지원|직접 호출|한 번 호출' <<<"$entry"; then
    fail "obsolete automatic plugin invocation in $create"
  fi
  if [[ "$language_dir" == skills ]]; then
    reuse='selected alongside'
    load='automatically load'
    assert_contains "$create" 'Only if still unclear'
    assert_contains "$create" 'User Decisions'
    assert_contains "$create" 'without another prompt'
    assert_contains "$save" 'full brief link'
    assert_contains "$save" 'save-only'
    assert_contains "$save" 'relevant comments'
    assert_contains "$save" 'exactly one complete match'
    assert_contains "$save" 'atomically rename'
    assert_contains "$implement" 'repeat dispatch'
    assert_contains "$implement" 'one fresh reviewer'
    assert_contains "$implement" 'Only the main agent manages'
    assert_contains "$implement" 'exclusively to isolated implementers'
    assert_contains "$implement" 'Never forward a copy or summary'
    assert_contains "$implement" 'Default to one implementer'
    assert_contains "$implement" 'independent work with disjoint edits'
    assert_contains "$implement" 'confirm edits have stopped before reassignment'
    assert_contains "$implement" 'Stop implementation if no implementer is available'
    assert_contains "$implement" 'history isolation cannot be verified'
    assert_contains "$implement" 'Preserve existing changes'
    assert_contains "$implement" 'first assign each fix to its original implementer'
    assert_contains "$implement" 'only if that owner cannot be reused'
    assert_contains "$implement" 'the main agent reruns affected checks'
    assert_contains "$implement" 'same reviewer within one review stage'
    assert_contains "$implement" 'Only implementers edit conflicting content'
    assert_contains "$implement" 'Do not create an implementer for steps without edits'
    assert_absent "$implement" 'Delegate independent work when useful'
    assert_contains "$implement" 'Do not automatically push'
  else
    reuse='함께 선택'
    load='자동으로 불러'
    assert_contains "$create" '불명확할 때만'
    assert_contains "$create" '사용자 결정 사항'
    assert_contains "$create" '추가 입력 없이'
    assert_contains "$save" '전체 문서 링크'
    assert_contains "$save" '저장 전용'
    assert_contains "$save" '관련 댓글'
    assert_contains "$save" '후보가 하나일 때만'
    assert_contains "$save" '원자적으로 이름 변경'
    assert_contains "$implement" '중복 인계'
    assert_contains "$implement" '리뷰어 에이전트 한 명'
    assert_contains "$implement" '메인 에이전트만 승인 범위'
    assert_contains "$implement" '독립 구현자에게만 맡기세요'
    assert_contains "$implement" '대화 사본이나 요약을 전달하지'
    assert_contains "$implement" '기본은 구현자 한 명'
    assert_contains "$implement" '독립적이고 편집 영역이 겹치지'
    assert_contains "$implement" '편집 종료를 확인한 뒤에만 재배정'
    assert_contains "$implement" '구현자를 확보할 수 없거나'
    assert_contains "$implement" '이력 격리를 확인할 수 없거나'
    assert_contains "$implement" '구현을 중단하세요'
    assert_contains "$implement" '기존 변경을 보존하고'
    assert_contains "$implement" '원래 담당 구현자에게'
    assert_contains "$implement" '담당자를 재사용할 수 없을 때만'
    assert_contains "$implement" '메인이 영향받은 검사를 다시 실행'
    assert_contains "$implement" '동일 리뷰어에게 재검토'
    assert_contains "$implement" '충돌 내용은 구현자만 수정'
    assert_contains "$implement" '편집이 없으면 구현자를 만들지'
    assert_absent "$implement" '편집 영역을 분리해 독립 작업을 위임하세요'
    assert_contains "$implement" '자동으로 push하거나'
  fi
  [[ "$entry" == *"$reuse"*'plan:plan'*"$load"* || "$entry" == *"$reuse"*"$load"*'plan:plan'* ]] ||
    fail "missing Plan reuse or instruction loading in $create"
done
assert_absent "$repo_root/skills/create-dev-plan/agents/openai.yaml" '@Plan'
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
