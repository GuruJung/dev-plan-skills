---
name: implement-dev-plan
description: 명시적인 "$implement-dev-plan [<id>]" 요청이나 승인된 save-dev-plan 인계 직후에 저장한 기능을 구현하거나 재개합니다.
---

# 개발 계획 구현

별도 요청이 없으면 사용자 언어를 사용하세요. 명령, 경로, 식별자, enum과 키는 보존하세요.

## 진입

명시적 호출이나 `$save-dev-plan`의 저장 성공 또는 재사용 검증 직후 한 번의 인계에만 실행하세요. 인계에는 변경 없는 최신 검토안, 확정 ID, 아래 메타데이터와 이 대화에서 사용자가 `@Plan` 구현을 선택하거나 명확히 구현을 요청한 사실이 필요합니다. 초안, 다시 열린 결정, 저장 전용 요청과 중복 인계는 거부하세요. 댓글, `done`과 메타데이터만으로는 권한이 생기지 않습니다.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

이 스킬의 도구는 Linux/macOS에서 `.sh`를 Bash로, Windows에서는 `.ps1`을 PowerShell로 실행하고 종료 코드를 확인하세요.

워크플로 메타데이터나 추적 명세에 접근하기 전에 `../save-dev-plan/scripts/check-path.sh ROOT RELATIVE MODE` 또는 `../save-dev-plan/scripts/check-path.ps1 ROOT RELATIVE MODE`를 실행하세요. Git 공용 디렉터리나 등록된 작업 트리의 물리적 절대 경로와 계약에 따른 상대 경로를 쓰세요. 기존 경로는 `file` 또는 `dir`, 신규 생성은 `new`, 선택 경로는 `probe-file` 또는 `probe-dir`(`present` 또는 `missing`)을 사용하세요. 경로 구성 전 ID를 `^[0-9]{8}-[a-z0-9][a-z0-9-]*$`와 대조하세요. 후보, 계획, 명세, 상태, 증거와 복구 표시 파일은 목록 조회나 읽기 전에 검사하세요. 실패하면 중단하세요.

`<git-common-dir>/dev-plan-workflow/plans/<id>/`는 명시 또는 인계된 ID, 이 대화의 최근 기능, 현재 등록 작업 트리, 유일한 미종료 기능 순으로 찾으세요. 모호하면 질문하고 알 수 없는 ID나 잘못된 산출물에는 중단하세요.

일치하는 `state.json`(schema_version 2, `standard` 또는 `goal-loop`), 임시 `spec.md` 또는 커밋된 `spec_path`, 상태와 boolean `eval_required` 및 `smoke_required`가 일치하는 `plan.md`를 요구하세요. 종료 상태나 유효한 `integration.complete`가 있을 때만 계획 파일이 없어도 됩니다. 복구 시 smoke 정책을 상태와 대조하세요. 누락된 내용을 추측하거나 다른 경로를 찾지 마세요.

## 역할과 작업 인계

직접 호출과 자동 인계, `standard`와 `goal-loop` 모두 아래 원칙을 따르세요.

- 메인 에이전트만 승인 범위, 작업 트리 준비, 공유 상태의 원자적 기록, Git 변경(staging, 커밋, 브랜치, rebase), 체크포인트, 목표와 예산, 최종 검증 판단, 리뷰 조율, 통합과 사용자 보고를 맡습니다. 독립적인 탐색·분석·검증은 필요할 때 위임할 수 있습니다.
- 코드·테스트·문서·현재 명세의 내용 변경은 독립 구현자에게만 맡기세요. 재개, 검사 실패, 리뷰 수정과 최신 `main` 반영에도 적용합니다. 메인이 직접 편집하지 마세요. 완료 보고나 통합 복구처럼 편집이 없으면 구현자를 만들지 마세요.
- 기본은 구현자 한 명입니다. 메인은 같은 기능 작업 트리와 승인 범위에서 서로 독립적이고 편집 영역이 겹치지 않는 작업에만 구현자를 추가하세요. 공유 파일은 한 명에게 배정하세요. 병렬화만 불가능하면 한 명이 순차 진행하세요.

모든 구현자는 `fork_turns="none"` 또는 동등한 방식으로 계획 대화 이력을 상속하지 않고 시작해야 합니다. 대화 사본이나 요약을 전달하지 마세요. 기능 ID, 검증한 명세·계획·현재 명세 경로, 작업 트리, 브랜치와 기준 리비전, 현재 작업 상태, 담당 범위, 제약과 검증 정보만 전달하세요. 구현자에게 다음을 지시하세요.

1. 이 스킬을 재호출하거나 재위임하지 마세요. Git과 공유 실행 상태를 변경하지 마세요. 저장소 지침과 위 경로 검사 규칙을 따르고 승인된 명세와 로컬 계획, 현재 명세(있는 경우)를 읽으세요. 쓰기 전 브랜치를 확인하고 지정된 작업 트리와 담당 범위 안에서 구현하고 검증하세요. 중요한 누락·모호함·충돌이나 위험한 결정, 장애물이 있으면 멈추고 메인에 알리세요.
2. 편집을 멈추고 변경 파일, 실행한 검사와 결과, 미해결 사항과 편집 종료를 보고하세요. 리뷰 중에는 편집 없이 대기하세요.

메인은 사용자에게 불명확한 의도와 위험한 결정, 장애물을 확인하고 필요하면 재계획하세요. 모든 위임 결과를 회수해 미추적 파일을 포함한 실제 변경과 대조하고 편집 종료를 확인한 뒤에만 재배정, staging, 커밋, 체크포인트 생성·복원, rebase, 최종 검증, 리뷰나 통합을 진행하세요. 중단·재개 시에도 적용하세요.

구현자를 확보할 수 없거나 이력 격리를 확인할 수 없거나 이전 작업 결과·편집 종료가 불분명하면 구현을 중단하세요. 기존 변경을 보존하고 원인, 보존 상태와 문제 해결 후 같은 ID로 `$implement-dev-plan <id>`를 실행해 재개하는 방법을 알리세요.

## 준비 또는 재개

`integration.pending`이 있으면 다른 통합을 막고 해당 기능에서 완료와 롤백 중 하나를 선택받으세요. 완료 표시 파일이 있으면 먼저 복구하세요. 완료된 작업은 상태를 알리고 종료하세요.

`planned` 상태에서는 다음을 수행하세요.

1. 커밋이 있고 미추적 파일까지 깨끗한 유일한 `main` 작업 트리를 찾으세요. Git 공용 `info/exclude`에 `/.worktrees/`를 한 번만 등록하세요. `origin/main`이 설정됐으면 fetch하고 뒤처졌으면 fast-forward하며 분기했으면 중단하세요.
2. `feature/<id>`와 `<main-worktree>/.worktrees/<id>`를 사용하세요. 둘 다 없으면 main에서 `git worktree add -b`로 만드세요. 일치하는 쌍만 재사용하고 충돌하면 중단하세요.
3. 동봉한 도구로 명세를 승격하세요. 재진입 시 임시본이 없으면 HEAD에 커밋된 추적 명세를 요구하세요. 둘 다 있으면 도구로 동일성을 확인하고 승격을 마치세요. 불일치하면 중단하세요.

```text
scripts/promote-spec.sh \
  --metadata-dir <git-common-dir>/dev-plan-workflow \
  --feature-worktree <feature-path> \
  --feature-id <id>
```

```powershell
& "$SkillDir/scripts/promote-spec.ps1" -MetadataDir $MetadataDir -FeatureWorktree $FeatureWorktree -FeatureId $FeatureId
```

계획된 기능의 승격 성공 후 `prepared`, 실제 작업 트리, 브랜치, 명세 커밋 체크포인트와 시각을 원자적으로 기록하세요. 이 커밋부터 진행하세요. 기능 작업은 해당 작업 트리에서만 하고 쓰기 전 브랜치를 확인하세요.

중단된 작업은 계획, 명세와 상태를 Git 작업 트리, 브랜치, HEAD, merge-base, 미추적 파일을 포함한 변경, 커밋, 목표, 검증, 리뷰와 통합 증거에 대조하세요. 아래 절차로 main을 재검증하세요. Git을 기준으로 차이를 알리고 복구 방법을 선택받은 뒤 수정하세요. 명시적 승인 없이 사용자 작업을 버리거나 기존 기능 작업을 초기화·이동·제거하지 마세요.

## 구현

구현자는 추적된 의도와 로컬 계획을 따르세요. `Current Spec Impact`를 `docs/dev-plans/current-spec.md`에 적용하세요. `No change`이면 언어가 달라도 그대로 두세요. `add`, `replace`, `remove`이면 범위, 유지할 의도와 근거를 보존하고 관련 명세를 연결하세요. 현재 결정만 남기세요. 파일이 없으면 이번 기능을 포함해 새 체계의 결정으로 한정하세요. 전체 서술을 추적 명세의 주된 언어에 맞추되 frontmatter, 코드, 명령, 경로, 식별자, enum과 키는 판별에서 제외하고 보존하세요. 불명확하면 메인에 알리세요.

### 목표 루프 전용

메인은 코드 변경 전 `Goal Contract`를 읽으세요. 네이티브 목표를 조회해 ID와 목표문이 일치할 때만 이어가세요. 없으면 만드세요. 무관한 미완료 목표는 중지, 정리나 교체 전에 질문하세요. 목표 도구가 없으면 정확한 `/goal <objective>`를 제시하고 시작을 기다리세요.

토큰을 포함한 한도는 승인된 값만 쓰세요. 깨끗한 기준선에서 작업 트리를 편집하는 실험은 순차적으로 수행하세요. 매번 매개변수, 지표, 보호 기준, 시간, 예산과 HEAD를 기록하세요. 동점 규칙에 따라 유효한 개선만 커밋하세요. 실패·악화된 에이전트 변경은 실험과 겹치지 않게 최선의 체크포인트로 복원하세요. 예상 밖 변경에는 중단하세요. 예산을 소진하면 재계획하세요. 목표와 보호 기준 검증 후에만 완료하고 토큰 예산이 있으면 네이티브 사용량을 보고한 뒤 최선의 체크포인트를 검증·리뷰하세요.

## 검증

논리적으로 커밋한 깨끗한 기능 HEAD와 확인한 main SHA에 증거를 연결하세요. 검사 실패 등으로 수정이 필요하면 구현으로 돌아가세요. 변경 후 위험을 재평가하고 영향받은 검증과 리뷰를 갱신하세요. 필수 검사, 합의한 전수 검사, 목표·보호 기준 측정과 전체 변경 리뷰를 유지하세요. 계약 변경은 명시적으로 합의하세요. 검사 실패나 실행 불가는 성공으로 처리하지 마세요.

- `eval_required: true`이면 계약 전체를 실행해 명령, 결과, 소요 시간, HEAD와 시각을 `eval-results.json`에 기록하세요. 그 외에는 실제 검증과 생략 이유를 남기세요.
- 누적 결과는 파일의 안정성과 생성 로직·기준·입력·환경 변경 후 유효성을 구분하세요. 충분한 측정값은 재평가하고 이전 결과에 적용되는지 확인하세요. 변경·누락·의심 파일과 의존 결과부터 검사하고 확대 근거를 남기세요. 자원 변경이나 기록 누락만으로 전수 검사하지 마세요.
- 저위험 변경에서 검증을 마친 결과가 여전히 유효하고 기록한 경로·크기·신뢰할 수 있는 수정 시각이 일치하며 손상 의심이 없으면 재확인 없이 증거를 재사용하세요. 이는 내용 동일성을 증명하지 않습니다. 재사용과 재개를 위한 기준·출처·범위·근거를 새 실행과 구분해 기록하세요. 과거 결과나 승인을 새 HEAD의 것으로 표시하지 마세요.
- CPU·메모리·I/O 한도 내에서 독립 검사를 병렬로 실행하거나 부적절한 이유를 기록하세요. 검증까지 포함해 호스트·종류별로, 필요하면 장치별로 할당·중지·재개를 독립 관리하세요. 기본 중지는 새 배정을 막고 진행 중인 작업을 마칠 때까지 기다립니다. 즉시 반환 시 안전한 중단·체크포인트·재배정을 검토하세요. 불가피한 공유 영향을 알리고 변경을 최소화하세요.

## 독립 리뷰

검증 후 구현에 참여하지 않은 새 리뷰어 에이전트 한 명을 사용하세요. 불가능하면 통합 전에 중단하세요. 추적 명세와 승인 기준, SHA로 구분한 main과 최종 현재 명세, 비교 기준, 기능 HEAD, 전체 병합 diff 대상, eval 결과나 생략 사유를 포함한 실제 검증 증거만 제공하세요. 다음을 지시하세요.

- 읽기 전용으로 작업하세요. 편집·커밋·push·댓글·위임은 금지합니다. 적용되는 `AGENTS.md`, override, 리뷰 지침, 명세와 증거를 읽으세요. merge-base부터 HEAD까지 전체 diff, 각 변경 경로의 주변 코드, 테스트와 호출부를 검사하세요. 결함 발견 후에도 계속하세요.
- 최신 main 의도와 `Current Spec Impact`에 비춰 충돌과 누락을 확인하세요. 증거 유효성, 재사용, 범위와 병렬 수행을 검토하세요. 체크리스트 밖의 위험도 살피세요.
- 이번 변경으로 발생했고 실제 사례가 있는 의미 있는 수정 가능 결함만 보고하세요. 추측, 기존 문제, 의도한 변경과 사소한 지적은 제외하세요. `[P1] Imperative title - path:line` 형식으로 심각도순 정리하세요. diff와 겹치는 최소 행과 해당 규칙 원문 위치를 인용하세요. 종합 평가, 공백, 위험과 승인 여부를 명시하세요.

P0-P2는 반드시 수정하세요. 메인은 각 지적의 원래 담당 구현자에게 최신 작업 기준, 해당 지적과 검증 조건을 전달해 먼저 수정을 맡기세요. 같은 기능의 담당자를 재사용할 수 없을 때만 위 회수·종료 확인 후 동일한 격리 조건으로 새 구현자를 배정하세요. 교체도 불가능하면 위 중단 절차를 따르세요.

수정 결과를 회수한 뒤 메인이 영향받은 검사를 다시 실행하고 증거를 갱신하세요. 같은 리뷰 단계에서는 동일 리뷰어에게 재검토받으세요. 판정, 증거와 남은 P3는 `review.md`에, P3는 상태에도 기록하세요. P0-P2가 없는 명시적 승인이 필요합니다.

## main 재검증

통합 전, 재개 시, main 변경 시마다 main 청결 상태와 fetch 검사를 반복하세요. 분기하면 `integration-blocked`로 설정하세요. main이 조상이 아니면 메인이 rebase를 진행하세요. 충돌로 HEAD가 분리된 경우 메인과 구현자는 쓰기 전 지정된 기능 작업 트리에서 해당 기능 브랜치의 rebase가 진행 중인지 확인하세요. 대상을 확인할 수 없으면 중단하세요. 승인 의도가 충돌하면 중단하고 재계획하세요. 충돌 내용은 구현자만 수정합니다. 메인은 결과 회수와 편집 종료 확인 후 staging하고 rebase를 계속하세요.

`No change`이거나 diff가 같아도 해당 SHA의 main 현재 명세를 읽고 승인 의도, 영향과 결과 트리에 대조하세요. 근거는 연결된 관련 명세에서 확인하세요. 프로젝트 지침을 확인하고 중요한 공백은 질문하세요. 의도가 충돌하면 재계획하세요.

검증·리뷰 기록에 확인한 main SHA, 의미상 영향, 재실행 또는 재사용 판단을 남기세요. 실제 병합 diff나 관련 의도·제약·기준이 바뀌면 새 리뷰어를 사용하세요. 그 외에는 가능하면 이전 리뷰어와 새 HEAD의 승인을 갱신하세요. main이 갱신되면 반복하세요.

## 통합

검증·승인된 깨끗한 HEAD에만 `integration-ready`, `validated_feature_head`, `validated_main_sha`를 설정하세요. smoke가 필요하면 측정한 eval 시간이나 별도 실행으로 안전한 로컬 명령이 계획 한도(기본 60초)에 맞는지 확인하세요. `smoke_required: false`이면 smoke 인자를 `--skip-smoke` 또는 `-SkipSmoke`로 바꾸세요. 복구 정책을 완화하지 마세요. 재확인 없이 진행하세요.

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

- `integrated`이면 검증한 main과 기능 트리에 squash 커밋을 대조하세요. 기능 HEAD와 구분한 `integrated_main_sha`와 종료 상태를 원자적으로 기록한 뒤 `integration.complete`를 제거하세요. 표시 파일로 복구할 때는 Git을 확인하고 동일하게 도구를 다시 실행하세요.
- `stale-main` 또는 `not-fast-forward`이면 재검증하세요. `smoke-rolled-back`이면 `needs-replan`으로 설정하세요. `recovery-required`이면 복구 전까지 통합을 막으세요. 그 외 실패에도 중단하세요.
- 보류된 통합 복구는 선택에 따라 기존 인자에 `--recover-pending finish` 또는 `--recover-pending rollback`(`-RecoverPending finish` 또는 `-RecoverPending rollback`)을 추가하세요. 필수 smoke를 생략하지 마세요.

자동으로 push하거나 브랜치 또는 작업 트리를 삭제하지 마세요.
