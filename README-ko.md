# Dev Plan Skills

[English](README.md)

Dev Plan Skills는 사용자와 함께 확정한 개발 계획을 구현·검증·독립 리뷰·통합까지
이어 주는 Codex 스킬 모음이다. 기능 명세는 Git에서 추적하고 실행용 계획 사본은 로컬
Git 메타데이터에 저장한다. 로컬 사본을 정리한 뒤에도 `@Plan` 검토 문서에는 전체
구현 계획이 남을 수 있다.

워크플로는 세 스킬을 제공한다.

- `$create-dev-plan`은 사용자를 인터뷰해 결정 완료 계획을 만든다.
- `$save-dev-plan`을 직접 호출하면 확정 계획을 구현하지 않고 저장한다.
- `$implement-dev-plan`은 저장된 계획을 구현·검증·리뷰·통합한다.

## 설치

Codex에 "이 저장소의 dev-plan 스킬 세 개를 설치하고 확인해 줘"라고 요청할 수 있다.
직접 설치할 때는 아래에서 환경에 맞는 명령을 선택한다. 모든 환경에 Git이 필요하다.

| 운영체제 | 실행 환경 |
|---|---|
| Linux | Bash와 flock 또는 Perl |
| macOS | 기본 Bash 3.2와 시스템 Perl. Homebrew 불필요 |
| Windows | Windows PowerShell 5.1 또는 PowerShell 7. Git Bash와 WSL 불필요 |

```bash
git clone https://github.com/GuruJung/dev-plan-skills.git
cd dev-plan-skills
scripts/install-global-skills.sh
scripts/install-global-skills.sh --check
```

```powershell
git clone https://github.com/GuruJung/dev-plan-skills.git
cd dev-plan-skills
.\scripts\install-global-skills.ps1
.\scripts\install-global-skills.ps1 -Check
```

설치 스크립트는 `skills/`의 영문 스킬을 독립된 디렉터리로 복사한다.
`DEV_PLAN_WORKFLOW_TARGET_ROOT`로 위치를 지정할 수 있다. 지정하지 않으면
`$CODEX_HOME/skills/`, `~/.codex/skills/`, `~/.agents/skills/`에서 기존 설치본을 찾는다.
여러 곳에 설치되어 있으면 대상을 지정해야 한다. 첫 설치의 기본값은 `~/.agents/skills/`이다.
갱신이나 이동 후 설치 스크립트를 다시 실행한다. Codex가 스킬을 인식하지 못하면 새 세션을 시작한다.

## 빠른 시작

Codex에서 OpenAI 공식 `@Plan` 플러그인을 활성화한다. `$create-dev-plan`과 함께 원하는 변경을 설명한다.
`$`는 스킬 이름의 일부다. 아래 프롬프트를 Codex에 입력한다.

```text
$create-dev-plan <describe the change>
```

같은 기능의 `@Plan`이 진행 중이거나 함께 지정되면 해당 문서와 인터뷰를 이어간다.
그 외에는 활성화된 공식 `plan:plan` 지침을 자동으로 불러와 이 대화에 적용한다.
지침을 불러와도 플러그인 UI가 열리지 않을 수 있다. 공식 스킬을 확인하거나 읽을 수 없으면
설치 상태를 확인하고 `@Plan`과 `$create-dev-plan`을 함께 호출해 다시 시도한다.

요약과 링크로 연결된 Page 또는 Markdown 문서를 검토한다. 문서에는 `Tracked Feature Spec`과
`Local Implementation Plan`이 함께 들어 있다. 진행하려면 `@Plan`에서 구현을 선택하거나
해당 계획의 구현을 명확히 요청한다. 같은 대화의 최신 검토안을 `$save-dev-plan`으로 저장한
뒤, 확정된 feature ID로 `$implement-dev-plan`을 추가 확인 없이 이어서 실행한다. 저장에
실패하거나 저장물이 계획과 일치하지 않으면 구현을 시작하지 않는다.

합의한 범위가 바뀌면 다시 검토한다. 세부 사항에 동의하거나 Page를 `done`으로 표시해도
구현을 승인한 것으로 보지 않는다. 저장만 하려면 `$save-dev-plan`을 직접 호출한다.

### 구현 실행 요건

직접 호출과 자동 인계 모두 계획 대화 이력을 상속하지 않는 별도 구현자가 필요하다.
메인 에이전트는 진행과 Git 작업, 최종 검증 판단과 통합을 맡는다. 구현자는 승인된 명세와
로컬 계획을 읽고 편집과 검증을 맡는다. 기본은 한 명이며 독립적이고 편집 범위가 겹치지
않는 작업만 병렬로 배정할 수 있다. 별도 리뷰어가 전체 변경을 검토하며, 리뷰 수정은
원래 담당 구현자를 재사용할 수 없을 때만 새 독립 구현자에게 맡긴다.

구현자를 확보할 수 없거나 이력 격리를 확인할 수 없으면 메인이 직접 편집하지 않고 구현을 중단한다.
기존 변경을 보존하고 중단 원인과 보존 상태를 알린다. 원인을 해결한 뒤 같은 ID로
`$implement-dev-plan <feature-id>`를 실행해 재개한다. 편집 없는 완료 보고나 통합 복구에는
구현자가 필요 없다.

## 스킬 역할

| 스킬 | 호출 시점 | 결과 |
|---|---|---|
| `$create-dev-plan` | `@Plan`과 변경을 계획하려고 명시적으로 호출 | 저장소를 조사하고 사용자와 결정을 확정하며, 지속 기능 명세와 로컬 구현 계획을 분리한다. 계획 중에는 저장소를 변경하지 않는다. |
| `$save-dev-plan` | 최종 검토 후 저장만 하려는 경우 | 최신 확정 계획을 Git 공용 metadata에 저장하고 feature ID를 알려 준다. 직접 호출만으로는 구현을 시작하지 않는다. |
| `$implement-dev-plan <feature-id>` | 구현하거나 재개하려면 명시적으로 호출 | 격리된 feature worktree에서 명세 승격, 구현, 필요한 검증, 독립 리뷰를 수행하고 검증된 tree를 `main`에 단일 squash commit으로 통합한다. |

### 수동 저장과 구현

최종 검토 후 저장만 하려면 첫 번째 프롬프트를, 구현할 준비가 되면 두 번째 프롬프트를 사용한다.
자동 인계가 중단되면 먼저 원인을 해결한다. 이미 저장에 성공했다면 보고된 ID를 바로 사용한다.

```text
$save-dev-plan
$implement-dev-plan <feature-id>
```

첫 호출이 알려 준 `<feature-id>`를 두 번째 호출에 사용한다. 중단된 작업을 재개할 때도
같은 `$implement-dev-plan <feature-id>` 형식을 사용한다. 구현이 성공해도 자동으로
`push`하거나 feature branch 또는 worktree를 삭제하지 않는다.

eval과 통합 후 smoke 계약은 각각 필요한 경우에만 만든다. 에이전트는 저장소 필수 검사,
변경의 실제 위험과 검증의 유용성을 기준으로 판단하고 이유와 적절한 검증 방법을 계획에
기록한다. 계약을 생략해도 승인 기준과 독립 리뷰는 유지하며, 검사 실패나 환경 부족을
성공으로 처리하지 않는다. smoke가 불필요하면 추가 사용자 확인 없이 통합·완료한다.
계획에는 관련 프로젝트 리뷰 규칙과 회귀·경계 사례를 반영하며, 독립 리뷰는 전체 변경을
검토한다.

standard와 goal-loop 모두 변경 영향에 따라 검증 범위를 정한다. 저위험 변경에서 이전에
검증한 완료 결과물의 기준이 유효하고 기록된 경로·크기·수정 시각이 같으면, 매번 확인을
요청하거나 내용을 다시 읽지 않고 증거를 재사용할 수 있다. 메타데이터 일치는 내용 동일성의
증명은 아니며 작성 중이거나 기록이 없거나 수정 시각을 신뢰하기 어렵거나 손상이 의심되는
파일에는 이 가정을 적용하지 않는다. 변경·누락 파일과 의존 결과부터 검사하고, 판정 기준이
바뀌면 기존 측정값의 충분성을 판단해 재평가한다. 독립 검사는 승인된 CPU·메모리·I/O
한도 내에서 병렬 수행하고, 부적절하면 이유를 남긴다. 필수 검사와 명시적인 내용 전수 검사
계약, 목표·guardrail 측정과 전체 변경의 독립 리뷰는 유지한다.

자원은 호스트·종류별로, 개별 GPU 제어가 필요하면 장치별로 독립 관리한다. 특정 자원의
중지 기본값은 신규 배정을 막고 실행 중 작업의 완료를 기다리는 것이며, 다른 자원의 할당량과
활성 상태를 자동 변경하지 않는다. 즉시 반환 요청은 안전한 중단 가능성을 따로 판단한다.
실제 공유 의존성으로 영향이 불가피하면 범위를 밝히고 필요한 조치만 수행한다.

## 워크플로 산출물

계획 문서는 Git 이력과 별개다. 로컬 정리 후에도 Page에는 전체 구현 계획이 남을 수 있다.
새 복제본에서 `$create-dev-plan`은 `docs/dev-plans/current-spec.md`가 있으면 읽고
결정 근거가 필요할 때 관련 명세 링크를 따라간다. 이전 Page는 필요하지 않다.
저장소를 복제해도 대기 중인 계획이나 실행 상태가 이전되지는 않는다.

확정 계획은 `<git-common-dir>/dev-plan-workflow/plans/<id>/` 아래에 `spec.md`, `plan.md`,
`state.json`으로 원자적으로 저장된다. 구현을 시작하면 지속 기능 명세만
`docs/dev-plans/specs/<id>/spec.md`로 승격되어 commit된다. 로컬 구현 계획은 실행과 복구를
위해 Git metadata에 남고, 통합과 적용되는 사후 검증의 성공을 완료 marker로 기록한 뒤에만 삭제된다.

`docs/dev-plans/current-spec.md`는 새 워크플로가 도입하거나 바꾼 현재 의도를 정규화한다.
과거 spec의 합본이나 연대기가 아니다. source code와 tests는 동작의 source of truth이고,
current spec은 명시된 coverage 안에서 의도의 기준이다. 현재 의도를 보존하는 순수 refactor는
feature spec만 추가한다. current spec의 의미가 바뀌면 문서 전체의 서술 언어를 feature
spec의 주된 서술 언어에 맞춘다. `No change`이면 번역하지 않는다.

통합 전에는 최신 main의 current spec을 다시 읽고 이번 기능의 승인된 의도 및 rebase 결과와
대조한다. feature diff가 같아도 관련 의도·제약·승인 기준이 바뀌면 새 독립 reviewer가
검토한다. 승인 의도 간 충돌은 재계획하고, 수정과 재검증 범위는 변경 영향에 따라 정한다.

## 업데이트·제거·복원

### 업데이트

원하는 저장소 revision을 받은 뒤 설치와 검사를 다시 실행한다.

```bash
scripts/install-global-skills.sh
scripts/install-global-skills.sh --check
```

```powershell
.\scripts\install-global-skills.ps1
.\scripts\install-global-skills.ps1 -Check
```

### 제거

```bash
scripts/uninstall-global-skills.sh
```

```powershell
.\scripts\uninstall-global-skills.ps1
```

제거 스크립트는 현재 설치본을 백업하고 관리 대상 세 스킬을 함께 제거한다. 설치된 스킬이
하나도 없으면 변경 없이 성공하며, 다른 이름의 항목은 건드리지 않는다.

### 백업 복원

설치·제거 시 출력한 `backup:` 경로에서 원하는 백업 세트를 선택한다. 백업 기본 위치는
`target:` 경로의 상위 디렉터리 아래 `skill-backups/dev-plan-workflow/`이다.
`DEV_PLAN_WORKFLOW_BACKUP_ROOT`로 변경할 수 있다. 첫 설치처럼 이전 설치본이 없으면
백업을 만들지 않는다.

수동 복원 시 다른 설치·제거 작업을 중지하고 대상에 세 스킬 이름이 모두 없는지 확인한다.
링크나 junction이 있으면 중단한다. 선택한 백업에서 존재하는 관리 대상 스킬 디렉터리를
원래 위치로 복사한다. Linux와 macOS에서는 `cp -a`, Windows에서는
`Copy-Item -LiteralPath`와 `-Recurse -Force`를 사용한다. 백업과 복원본의 상대 경로,
파일 내용과 해당 환경의 권한을 비교한다.

복원한 스킬을 Codex가 인식하지 못하면 새 세션을 시작한다. 복원본이 현재 저장소보다 오래된
버전이면 다음 설치 때 다시 백업된 뒤 현재 저장소 버전으로 교체된다.

## 유지보수자 안내

### README 번역 동기화

`README.md`는 영문, `README-ko.md`는 한글이며 의미와 강도, 구조, 명령, 경로, 식별자와
제약이 같다. 어느 언어도 고정 편집 원본은 아니다.

의도한 원본을 수정한 뒤 대응본을 번역하기 전에 두 파일의 Git 상태와 파일시스템 mtime을
스냅샷한다. 정상 원본 후보는 정확히 ` M`, `M `, `MM` 상태다. 한쪽만 후보이면 그 파일을
원본으로 삼고, 양쪽 모두 후보이면 스냅샷한 mtime이 더 최신인 파일을 원본으로 삼는다.
깨끗한 쌍은 원본을 선정하지 않는다. mtime이 같거나 어느 파일에 `A`, `D`, `R`, `U`,
untracked 또는 다른 `M` 이외의 변경이 있으면 중단하고 사용자의 명시적 선택을 받는다.

동기화가 끝날 때까지 원본 선정을 고정한다. 이후 예상 밖 변경이 생기면 덮어쓰지 않고
중단한다. 대응본을 번역하고 전체 문서를 대조한 뒤 다음을 실행한다.

```bash
tests/test-readme-sync.sh
```

테스트는 구조, 언어 경계, 링크, 명령과 핵심 계약을 검사하지만 필수 의미 번역 리뷰를
대신하지 않는다.

### 스킬 번역 편집과 동기화

`skills-ko/<skill>/SKILL.md`와 `skills/<skill>/SKILL.md`는 의미와 강도가 같은 한글·영문
대응본이며 어느 언어도 고정 편집 원본은 아니다. 기존 tracked 쌍의 행동을 바꾸기 전에
Git 상태와 파일시스템 mtime을 스냅샷한다.

```bash
git status --short -- skills-ko/<skill>/SKILL.md skills/<skill>/SKILL.md
stat -c '%y %n' -- skills-ko/<skill>/SKILL.md skills/<skill>/SKILL.md
```

정상 원본 후보는 정확히 ` M`, `M `, `MM` 상태다. 한쪽만 후보이면 그 파일을 원본으로
삼고, 양쪽 모두 후보이면 더 최신인 스냅샷 mtime의 파일을 원본으로 삼는다. 깨끗한 쌍은
동기화하지 않는다. mtime이 같거나 `A`, `D`, `R`, `U`, untracked 또는 다른 `M` 이외의
변경이 있으면 사용자의 명시적 선택을 받는다.

선정한 원본은 동기화가 끝날 때까지 고정하고 예상 밖 변경을 덮어쓰지 않는다. 선정한 원본이
한글이면 대응본을 영문으로, 영문이면 대응본을 한글로 의미와 강도가 같도록 번역한다. 명령,
경로, 식별자, enum 값, YAML 또는 JSON 키는 원형을 유지한다. `skills/`에서 설치되는 파일에는
영어 ASCII 텍스트만 포함하며 한글 대응본이나 개발용 파일을 복사하지 않는다.
`agents/openai.yaml`과 실행 스크립트는 한글 대응본 없이 영문으로 직접 관리한다.

두 문서를 대조한 뒤 동기화 상태를 기록하고 검사한다.

```bash
scripts/record-skill-sync.sh
scripts/check-skill-sync.sh
tests/test-skill-sync.sh
```

기록 명령은 번역하거나 원본을 선정하지 않는다. 언어 경계와 paired change를 검증한 뒤
현재 체크섬을 원자적으로 기록한다. 한쪽만 바뀐 상태를 거부하고 tracked 체크섬 상태가
Git `HEAD`와 같아야 한다. `skills-ko/.sync-state.sha256`을 직접 편집하거나 삭제하지 않는다.
상태가 없거나 수정·손상됐으면 현재 내용으로 재기준화하지 말고 Git에서 복구한다. 의미
동등성은 구현 검토와 독립 리뷰에서 검증한다.

### 설치 안전 세부사항

설치본 하나라도 원본과 다르면 설치 스크립트는 세 스킬 전체를 staging하고 검증한 뒤
설치본 전체를 백업하고 원자적으로 교체한다. 실패하면 설치 전 상태로 되돌린다. 설치와
제거는 같은 배타 잠금을 사용한다.

관리 대상 이름은 `create-dev-plan`, `save-dev-plan`, `implement-dev-plan`뿐이다. 다른
이름은 무시한다. 관리 이름의 symbolic link는 따라가거나 교체하지 않고 안전하게 실패한다.
워크플로 전체 단위의 최근 백업 5세트만 유지한다.

격리 검증에는 `DEV_PLAN_WORKFLOW_TARGET_ROOT`와 `DEV_PLAN_WORKFLOW_BACKUP_ROOT`를 함께
설정한다. 제거된 `FEATURE_WORKFLOW_*`, `~/.agents/skill-backups/feature-workflow/`,
`.feature-workflow-*` namespace는 지원하지 않는다. 이전 환경변수가 설정돼 있으면 기본
전역 경로로 조용히 fallback하지 않고 실패한다.

### 스킬 개선

다른 프로젝트에서 문제를 발견해도 전역 설치본을 직접 수정하지 않는다.

1. 소비 프로젝트의 작업을 안전한 checkpoint에 보존한다.
2. 스킬 이름, 이 저장소의 Git commit, 호출, 기대·실제 동작, 최소 재현, 관련 출력과 diff,
   작업 차단 여부를 포함한 보고서를 준비한다.
3. 이 저장소에서 새 Codex 세션을 열고 보고서를 전달한다.
4. `$create-dev-plan`, `$save-dev-plan`, `$implement-dev-plan`으로 행동 변경을 계획·구현한다.
5. feature worktree의 후보 스킬을 최소 재현과 독립된 새 세션으로 검증한다. 후보 테스트를
   위해 전역 설치본을 바꾸지 않는다.
6. 검증된 feature tree를 단일 squash commit으로 `main`에 통합하고 소비 프로젝트에서 실패
   단계를 다시 실행한다.

canonical 작업 디렉터리는 깨끗한 `main`으로 유지한다. 스킬 변경은 feature worktree에서
수행하고 Git commit hash를 설치본의 버전 식별자로 사용한다. 통합된 변경을 인식하지 못하면
새 세션을 시작하거나 기존 세션을 resume한다.
