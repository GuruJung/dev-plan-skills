#!/usr/bin/env bash
set -euo pipefail

script_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
english_readme=$repo_root/README.md
korean_readme=$repo_root/README-ko.md
agents_file=$repo_root/AGENTS.md

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

assert_contains() {
  local file=$1 expected=$2
  grep -Fq -- "$expected" "$file" || fail "missing text in $file: $expected"
}

assert_order() {
  local file=$1 marker line previous=0
  shift
  for marker in "$@"; do
    line=$(grep -nF -m1 -- "$marker" "$file" | cut -d: -f1) ||
      fail "missing ordered section in $file: $marker"
    ((line > previous)) || fail "section is out of order in $file: $marker"
    previous=$line
  done
}

[[ -f "$english_readme" && ! -L "$english_readme" ]] ||
  fail "missing or invalid English README: $english_readme"
[[ -f "$korean_readme" && ! -L "$korean_readme" ]] ||
  fail "missing or invalid Korean README: $korean_readme"

perl -Mstrict -Mwarnings -MEncode=decode,FB_CROAK -e '
  for my $path (@ARGV) {
    open(my $file, "<:raw", $path) or die "$path: $!";
    local $/;
    my $content = decode("UTF-8", scalar <$file>, FB_CROAK);
    my $hangul = $content =~ /[\x{AC00}-\x{D7A3}]/;
    die "Unexpected Hangul content in $path" if $hangul != ($path eq $ARGV[1]);
  }
' "$english_readme" "$korean_readme" "$agents_file"

assert_contains "$english_readme" '[Korean](README-ko.md)'
assert_contains "$korean_readme" '[English](README.md)'
assert_contains "$agents_file" '`README.md` is the English document and `README-ko.md` is its Korean counterpart.'
assert_contains "$agents_file" 'Neither language is a fixed source.'
assert_contains "$agents_file" 'after modifying the intended source and before translating the counterpart'
assert_contains "$agents_file" 'then pass `tests/test-readme-sync.sh`.'

assert_order "$english_readme" \
  '## Installation' \
  '## Quick start' \
  '## Skill reference' \
  '## Workflow artifacts' \
  '## Updating, uninstalling, and restoring' \
  '## Maintainer guide'
assert_order "$korean_readme" \
  '## 설치' \
  '## 빠른 시작' \
  '## 스킬 역할' \
  '## 워크플로 산출물' \
  '## 업데이트·제거·복원' \
  '## 유지보수자 안내'

for marker in \
  'scripts/install-global-skills.sh' \
  'scripts/install-global-skills.sh --check' \
  'scripts/uninstall-global-skills.sh' \
  '$create-dev-plan' \
  '$save-dev-plan' \
  '$implement-dev-plan <feature-id>' \
  '@Plan' \
  'plan:plan' \
  'Tracked Feature Spec' \
  'Local Implementation Plan' \
  'docs/dev-plans/current-spec.md' \
  '<git-common-dir>/dev-plan-workflow/plans/<id>/' \
  'docs/dev-plans/specs/<id>/spec.md' \
  'tests/test-readme-sync.sh'; do
  assert_contains "$english_readme" "$marker"
  assert_contains "$korean_readme" "$marker"
done

assert_contains "$english_readme" 'A direct invocation does not start implementation.'
assert_contains "$korean_readme" '직접 호출만으로는 구현을 시작하지 않는다.'
assert_contains "$english_readme" 'does not automatically `push` or delete the feature branch or worktree.'
assert_contains "$korean_readme" '자동으로'
assert_contains "$korean_readme" '`push`하거나 feature branch 또는 worktree를 삭제하지 않는다.'
assert_order "$english_readme" \
  "saves the same conversation's" \
  'and then continues with `$implement-dev-plan`'
assert_contains "$english_readme" 'Implementation does not start when saving'
assert_contains "$english_readme" 'fails or the saved artifacts do not match the plan.'
assert_order "$korean_readme" \
  '같은 대화의 최신 검토안을 `$save-dev-plan`으로 저장한' \
  'feature ID로 `$implement-dev-plan`을 추가 확인 없이 이어서 실행한다.'
assert_contains "$korean_readme" '실패하거나 저장물이 계획과 일치하지 않으면 구현을 시작하지 않는다.'

for file in "$english_readme" "$korean_readme"; do
  if grep -Ei '((Plan|Default)[ -](mode|모드)|Implement this plan)' "$file"; then
    fail "obsolete host instructions in $file"
  fi
  quick_start=$(awk '/^## (Quick start|빠른 시작)$/ { show = 1; next } /^## / { show = 0 } show' "$file")
  if grep -Ei 'starts it automatically|host cannot invoke|자동으로 시작한다|호스트가 직접 호출' <<<"$quick_start"; then
    fail "obsolete automatic plugin invocation in $file"
  fi
done
assert_order "$english_readme" 'If `@Plan` is active for this feature' 'Otherwise, it automatically loads' \
  'Review the summary' 'saves the same conversation'
assert_order "$korean_readme" '같은 기능의 `@Plan`이 진행 중이거나' '그 외에는 활성화된 공식 `plan:plan` 지침을 자동으로' \
  '문서를 검토한다' '같은 대화의 최신 검토안'

# Both entry paths require isolation and describe recovery using the saved ID.
assert_order "$english_readme" '### Implementation requirements' '$implement-dev-plan <feature-id>' '## Skill reference'
assert_order "$korean_readme" '### 구현 실행 요건' '$implement-dev-plan <feature-id>' '## 스킬 역할'
for marker in 'require a separate implementer who does not' 'inherit the planning conversation' \
  'The main agent manages' 'The default is one implementer' 'A separate reviewer' \
  'only if the original owner cannot be reused' 'history isolation cannot be verified' \
  'the main agent stops' 'implementation without editing directly' 'preserves existing changes' \
  'then resume with the same ID'; do
  assert_contains "$english_readme" "$marker"
done
for marker in '계획 대화 이력을 상속하지 않는 별도 구현자가 필요하다' '메인 에이전트는 진행과' \
  '기본은 한 명' '별도 리뷰어' '원래 담당 구현자를 재사용할 수 없을 때만' \
  '이력 격리를 확인할 수 없으면 메인이 직접 편집하지 않고 구현을 중단' \
  '기존 변경을 보존하고' '원인을 해결한 뒤 같은 ID로'; do
  assert_contains "$korean_readme" "$marker"
done

english_blocks=$(mktemp "${TMPDIR:-/tmp}/readme-english-blocks.XXXXXX")
korean_blocks=$(mktemp "${TMPDIR:-/tmp}/readme-korean-blocks.XXXXXX")
cleanup() {
  rm -f -- "$english_blocks" "$korean_blocks"
}
trap cleanup EXIT

extract_fenced_blocks() {
  awk '
    /^```/ {
      inside = !inside
      print
      next
    }
    inside { print }
    END { if (inside) exit 2 }
  ' "$1"
}

extract_fenced_blocks "$english_readme" >"$english_blocks"
extract_fenced_blocks "$korean_readme" >"$korean_blocks"
cmp -s -- "$english_blocks" "$korean_blocks" ||
  fail 'English and Korean README code blocks differ'

english_level_two=$(grep -c '^## ' "$english_readme")
korean_level_two=$(grep -c '^## ' "$korean_readme")
[[ "$english_level_two" == "$korean_level_two" ]] ||
  fail 'English and Korean README top-level section counts differ'

printf 'All bilingual README synchronization tests passed.\n'
