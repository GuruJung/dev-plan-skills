---
name: implement-dev-plan
description: 저장된 신규 형식의 지속 기능 명세와 로컬 구현 계획을 준비, 구현, 평가, 독립 리뷰, 통합하거나 중단된 구현을 진단하고 재개합니다. 사용자가 기능 ID를 선택적으로 포함해 "$implement-dev-plan"을 명시적으로 호출했거나 승인된 같은 대화의 `$save-dev-plan` handoff가 위임한 경우에만 사용합니다.
---

# 개발 계획 구현

전체 구현과 최종 결과의 책임은 메인 대화에 두세요. 독립적으로 수행할 수 있는 탐색·분석·검증·구현 하위 작업은 필요할 때 subagent에 위임할 수 있습니다. 위임 여부와 작업 분배는 native 기능과 적용되는 지침에 따라 판단하며, 모든 작업에 위임을 의무화하지 마세요.

사용자가 다른 언어를 요청하지 않는 한 질문, 상태 안내와 서술형 산출물에는 현재 대화 언어를 사용하세요. 명령, 식별자, 경로, enum 값과 YAML/JSON 키는 원형을 유지하세요.

Linux와 macOS에서는 Bash로 아래 .sh 명령을 실행하세요. Windows에서는 아래 대응 명령을 PowerShell로 직접 실행하세요. 이 SKILL.md의 디렉터리를 기준으로 helper의 절대 경로를 구하고 Git Bash와 WSL에 의존하지 마세요. 경로 검증에서 junction을 포함한 reparse point를 거부하고 모든 helper의 종료 코드를 검사하세요.

## 기능 확인

다음 중 하나일 때만 실행하세요.

1. 사용자가 `$implement-dev-plan [<feature-id>]`를 명시적으로 호출했습니다.
2. 같은 대화의 최신 확정 `$create-dev-plan` 계획에 아래 handoff가 있고, 사용자가 `@Plan`에서 구현을 선택하거나 해당 최신 검토안의 구현을 직접 명확히 요청했으며, `$save-dev-plan`이 그 계획을 새로 저장했거나 기존 저장물과 동일함을 검증한 직후 확정 ID로 실행을 위임했습니다.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

위임에는 검증한 검토안이 그대로이고 저장한 ID와 일치해야 합니다. 초안, 다시 열린 결정, 직접 저장만 한 경우, `continuation: save-only`와 이미 실행에 넘긴 handoff는 거부하세요. 댓글이나 `done`은 승인이 아닙니다. marker만으로 선택이나 저장 성공을 추정하지 말고, 새 대화나 일반 implicit invocation으로 handoff 권한을 이어가지 마세요. delegated invocation에서는 `$save-dev-plan`이 전달한 확정 ID를 explicit ID처럼 사용하세요.

절대 공용 Git 디렉터리를 확인하고 `<git-common-dir>/dev-plan-workflow/plans/`에서 다음 순서로 ID를 찾으세요.

1. 명시적인 ID
2. 대화에서 가장 최근에 계획, 저장 또는 실행한 기능
3. 현재 등록된 worktree와 연결된 기능
4. terminal 상태가 아닌 유일한 기능
5. 그 외에는 후보를 보여 주고 사용자에게 선택 요청

알 수 없는 ID는 거부하세요. `state.json`에서 `schema_version`이 정확히 `2`이고 `feature_type`이 `standard` 또는 `goal-loop`인지 요구하세요. terminal 상태가 아니면 plain local `plan.md`를 요구하되, plain `integration.complete` marker가 있으면 아래 통합 복구를 위해 plan 부재를 허용하세요. 임시 `spec.md` 또는 state의 `spec_path`에 commit된 tracked spec 중 하나를 요구하세요. 필수 신규 산출물이 없거나 유효하지 않으면 내용을 추정하거나 다른 경로를 찾지 말고 무변경 중단하세요.

계획과 state의 `eval_required`·`smoke_required`를 확인하세요. 두 값은 독립적인 boolean이어야 하며 서로 일치해야 합니다. 기존 schema-v2 산출물에서 두 필드가 모두 없으면 기존 계약대로 둘 다 `true`로 해석하고 소급 완화하지 마세요. 한 필드만 없거나 타입·값이 불일치하면 무변경 중단하세요. 완료 복구로 plan이 없으면 state의 정책과 marker의 smoke 방식을 대조하세요.

## 계획된 기능 준비

상태가 `planned`이면 다음을 수행하세요.

1. 절대 공용 Git 디렉터리와 등록 worktree를 확인합니다.
2. `refs/heads/main` worktree가 정확히 하나인지 찾습니다.
3. `<git-common-dir>/info/exclude`에 `/.worktrees/`를 한 번만 추가합니다.
4. main에 commit이 있고 ignored되지 않은 untracked 파일까지 clean인지 요구합니다.
5. 설정되어 있으면 `origin/main`을 fetch하고, local main이 뒤처졌으면 fast-forward하며 diverge하면 중단합니다.
6. branch는 `feature/<id>`, worktree는 `<main-worktree>/.worktrees/<id>`를 사용합니다.
7. 둘 다 존재하고 일관되게 연결되면 재사용하고, 하나만 있거나 충돌하면 삭제·이동·reset·overwrite하지 않고 중단합니다.
8. 없으면 `git worktree add -b`로 생성합니다.
9. 아래 feature spec 승격을 완료합니다.
10. 상태를 `prepared`로 원자적으로 갱신하고 canonical worktree, branch, spec commit checkpoint와 timestamp를 기록합니다.

준비 후 추가 확인 없이 구현으로 계속하세요.

## Feature Spec 승격

이 SKILL.md 기준 bundled `scripts/promote-spec.sh`를 절대 경로로 호출하세요.

```text
scripts/promote-spec.sh \
  --metadata-dir <git-common-dir>/dev-plan-workflow \
  --feature-worktree <feature-path> \
  --feature-id <id>
```

```powershell
& "$SkillDir/scripts/promote-spec.ps1" -MetadataDir $MetadataDir -FeatureWorktree $FeatureWorktree -FeatureId $FeatureId
```

helper는 Git 공용 metadata와 `plans/<id>`까지 모든 경로 구성요소가 plain directory인지 검증합니다. 임시 `spec.md`를 state의 `docs/dev-plans/specs/<id>/spec.md` 계약 경로로 원자적으로 복사하고, 그 경로만 stage해 `docs(spec): add <id>` commit을 만듭니다. commit과 clean worktree를 검증한 뒤 임시 spec만 제거하고 local `plan.md`는 보존합니다. 다른 change, 충돌 destination, symlink, 누락된 local plan 또는 commit 실패에는 어느 산출물도 덮어쓰거나 삭제하지 않습니다.

재진입 시 tracked spec만 남아 있으면 HEAD에 commit됐는지 확인해 authoritative intent로 사용하세요. 임시·tracked spec이 모두 있으면 helper로 동일성을 확인해 승격을 끝내고, 다르면 중단하세요. 구현과 checkpoint는 spec commit에서 시작합니다.

모든 저장소 읽기, 편집, 명령, 테스트와 commit은 canonical feature worktree에서 수행하고 예상 branch인지 확인하세요.

위임된 작업에도 동일한 canonical feature worktree와 승인 범위를 적용하세요. 변경 범위를 분리하고 동일 파일의 동시 수정을 피하세요. 공유 실행 metadata 갱신, staging·commit, branch 조작, checkpoint 생성·복원과 통합 helper 실행은 메인 대화에서만 수행하세요.

checkpoint 생성·복원 및 최종 검증·독립 리뷰 전에 위임 결과를 회수하고 진행 중인 변경 작업이 모두 끝났는지 확인하세요. 최종 검증·리뷰·통합 중에는 새로운 변경 작업을 시작하지 말고, 변경이 필요하면 구현 단계로 돌아가 해당 증거를 갱신하세요.

## Current Spec 적용

구현 전에 tracked feature spec의 `Current Spec Impact`를 읽으세요.

- frontmatter, code block, 명령, 경로, 식별자, enum 값과 YAML/JSON 키를 제외한 tracked feature spec 본문의 주된 서술 언어를 판별합니다. 명확하지 않으면 current spec을 수정하기 전에 사용자에게 확인합니다.
- current spec이 없으면 feature spec의 서술 언어로 `docs/dev-plans/current-spec.md`를 만들고 새 체계 이후의 결정만 authoritative하다는 coverage와 승인된 현재 의도를 기록합니다.
- `add`, `replace`, `remove`이면 retained current intent, coverage와 결정 근거의 의미를 보존하면서 current spec 전체 서술을 feature spec 언어로 맞춘 뒤 현재 상태 문장으로 변경을 적용합니다. 명령, 경로와 식별자는 번역하지 않고, 일부만 번역한 혼합 언어 문서를 만들거나 연대기·superseded 문장을 남기지 않습니다. 현재 문맥에서 결정 이유가 필요하면 관련 feature spec을 연결합니다.
- `No change`이면 언어가 달라도 번역하지 않고 명시된 불변조건을 보존하며 current spec을 수정하지 않습니다.
- 최신 main의 current spec과 의미 충돌이 있으면 어느 의도도 임의로 선택하지 말고 재계획합니다. 아래 최신 main 재검증 절의 대조는 `No change`에도 적용합니다.

## 재진입 진단

새로 준비되고 구현·eval·review 증거가 없으면 첫 실행으로 취급합니다. 그 외에는 다음을 조사하세요.

- local plan, tracked feature spec, current spec과 state
- worktree, branch, HEAD, main과 merge-base
- staged, unstaged, untracked 변경과 merge-base 이후 commit
- authoritative eval·review HEAD와 해당 검증·리뷰에서 확인한 main SHA
- goal loop native goal 상태
- integration과 rollback 증거

Git을 source of truth로 취급하세요. metadata가 불일치하면 보여 주고 사용자가 복구 동작을 선택한 뒤에만 고치세요. 사용자 승인 없이 feature 작업을 버리거나 reset·제거하지 마세요.

`<git-common-dir>/dev-plan-workflow/integration.pending`이 있으면 다른 통합을 차단하고 matching 기능에는 기록된 정책에 따른 통합 마무리 또는 main rollback 선택을 요구하세요.

미완료 구현을 재개할 때는 아래 최신 main 재검증 절에 따라 main의 current spec을 다시 읽고 기존 증거의 유효성을 판단하세요. 완료 marker 복구는 기존 통합 복구 절차를 따르세요.

## 변경 영향에 따른 검증과 자원 관리

표준 기능, goal loop와 재진입 모두에 적용하세요. 재검증 전에 결과 생성, 판정 기준, 입력 데이터, 실행 환경과 기존 결과물에 대한 변경 영향을 확인하세요. 파일의 변경 여부와 현재 기준에서 결과의 유효성을 구분하고 자원 할당 변경만으로 과거 결과물 내용 전수 검사를 시작하지 마세요.

- 저위험 변경에서 이전에 검증한 완료 결과물의 기준이 여전히 유효하고 기록된 경로·크기·수정 시각이 같으면 내용을 다시 읽거나 매번 확인을 요청하지 않고 증거를 재사용할 수 있습니다. 메타데이터 일치는 내용 동일성의 증명이 아닙니다. 작성 중인 파일, 비교 기록 부재, 신뢰하기 어려운 수정 시각이나 손상 징후에는 이 가정을 적용하지 마세요.
- 변경·누락·의심 파일과 의존 결과부터 검사하세요. 영향 범위를 한정할 수 없거나 전체에 영향을 주는 변경이면 필요한 범위로 검사를 확대하고 전수 검사의 이유를 남기세요. 기록 부재만으로 불필요한 전수 검사를 시작하지 마세요.
- 판정 기준이 바뀌면 새 기준에 따라 재평가하되 충분한 기존 측정값을 활용하세요. 생성 로직 변경 시에는 과거 결과에도 새 요구사항이 적용되는지 판단하세요. 파일이 그대로라는 이유만으로 의미상 검증을 생략하지 마세요.
- 누적 결과물을 새로 검증할 때는 재사용에 필요한 경로·크기·수정 시각, 검증 기준·입력·환경과 증거 출처를 대상 프로젝트에 맞게 남기세요. 재개 시 유효한 완료 증거를 재사용하고 미완료·무효화된 범위를 검사하세요. 누적 결과물이 없는 작업에 별도 관리 절차를 강제하지 마세요.
- 독립 검사는 승인된 CPU·메모리·I/O 한도 내에서 병렬 수행하세요. 실행 중 작업과의 경쟁, 의존성이나 도구 제약으로 부적절하면 이유를 남기세요. 실제 실행한 검사와 재사용한 증거, 적용 범위·근거·남은 불확실성을 구분해 보고하세요.

저장소 필수 검사, 명시적인 내용 전수 검사 계약, 목표·guardrail 측정과 전체 변경의 독립 리뷰를 유지하세요. 기존 계약을 바꿔야 하면 명시적으로 합의하고, 재사용으로 실패·미실행을 성공으로 바꾸지 마세요.

자원을 할당할 때는 호스트와 자원 종류별로, 개별 GPU 제어가 필요하면 장치 식별자까지 구분해 할당·중지·재개 상태를 독립 관리하세요. 특정 단위의 변경이 다른 단위의 할당량·활성 상태를 자동 변경해서는 안 됩니다. 논리적인 독립성을 유지하되 별도 프로세스는 강제하지 마세요.

중지 기본값은 해당 자원의 신규 배정을 막고 실행 중 작업의 완료를 기다리는 것입니다. 중지 요청과 실제 반환 완료를 구분하고 재개 시 다른 단위의 설정을 초기화하지 마세요. 즉시 반환 요청은 해당 자원의 안전한 중단·checkpoint·재배정 가능성을 판단하고 무관한 자원을 함께 중단하지 마세요. 실제 공유 의존성으로 영향이 불가피하면 범위를 드러내고 필요한 조치만 수행하세요. 검증 작업에도 같은 자원 할당 경계를 적용하세요.

## 표준 기능 구현

local plan의 실행 범위 안에서 자율적으로 구현하되 feature spec과 current spec을 authoritative intent로 사용하세요. 요구사항 재해석이나 안전하지 않은 결정이 필요하거나 실제로 막히면 질문하세요.

계획의 적용되는 검증을 수행하세요. `eval_required: true`이면 전체 eval을 실행하고 command, result, duration, feature HEAD와 timestamp를 `eval-results.json`에 기록하세요. `false`이면 이 파일을 요구하지 말고 수동·의미 검토 등 실제 증거와 생략 이유를 남기세요. 저장소 필수 검사는 유지하고 실패나 환경 부족을 불필요로 바꾸지 마세요. 중요한 위험이 새로 드러나면 계약 필요성을 다시 판단하세요. authoritative review 전에 worktree가 clean이고 commit이 논리적으로 구성되어야 합니다.

## 네이티브 목표 루프

코드를 변경하기 전에 local plan의 완전한 `Goal Contract`와 tracked spec의 target·guardrail을 읽으세요.

goal 도구가 있으면 활성 goal을 확인해 같은 feature ID와 objective이면 채택하고, 완료되지 않은 다른 goal이 있으면 교체하지 말고 pause·clear 또는 중단 선택을 요구하세요. goal이 없으면 승인된 objective로 생성하고 승인된 token 수가 있을 때만 token budget을 전달하세요. 도구가 없으면 정확한 `/goal <objective>`를 출력하고 사용자가 시작할 때까지 기다리세요.

같은 worktree를 수정하는 실험은 순차적으로 수행하고 checkpoint 복원과 겹치지 않게 하세요. 각 실험은 clean baseline 또는 current best checkpoint에서 시작하고 승인된 search space만 바꾸세요. measurement와 guardrail, parameters, metric, duration, budget usage와 HEAD를 기록하세요. 유효한 개선만 best commit으로 보존하고 실패하거나 더 나쁜 agent 소유 변경은 best checkpoint로 복원하세요. 예기치 않은 사용자·동시 변경은 덮어쓰지 마세요.

모든 budget을 강제하세요. target에 도달하지 못한 채 소진되면 complete로 표시하지 말고 재계획 또는 goal pause·edit·clear를 요청하세요. target과 guardrail이 재현 가능하게 검증되면 goal을 complete로 표시하고, token budget이 있으면 goal 도구가 반환한 최종 token usage를 보고한 뒤 적용되는 최종 검증, 독립 리뷰와 통합을 계속하세요.

## Authoritative 결과와 독립 리뷰

검증과 review 결과를 clean feature HEAD에 연결하고 변경이 생기면 stale로 표시하세요. 새 HEAD에서는 변경 영향을 다시 판단해 적용되는 계약을 충족하세요. 영향받지 않은 개별 증거는 위 재사용 조건에 따라 출처·범위·근거를 새 검증 기록에 연결할 수 있지만 과거 실행을 새 HEAD에서 실행한 것처럼 기록하거나 이전 review 승인을 그대로 옮기지 마세요. goal loop는 verified best checkpoint의 target·guardrail과 적용되는 최종 검증을 확인합니다.

적용되는 검증을 마친 뒤 해당 변경의 구현에 참여하지 않았고 구현 context가 격리된 reviewer subagent 하나를 생성하고 다음만 제공하세요. 구현 agent의 자체 점검은 최종 독립 리뷰를 대신하지 않습니다. 별도 eval 계약이 없어도 독립 리뷰를 수행하며, 없는 결과를 통과로 표시하지 마세요.

- tracked feature spec과 승인 기준, 확인한 main SHA의 current spec 및 feature HEAD의 최종 current spec을 구분한 자료
- comparison ref와 feature HEAD
- 전체 merge diff target
- 실제 검증 증거와 계약 생략 이유, 해당하는 경우 eval results

reviewer는 read-only로 작업하고 파일 수정, commit, push, comment 게시 또는 위임을 하지 않습니다. 적용되는 root·scoped `AGENTS.md`, override와 연결된 리뷰 지침, spec, current spec, 실제 검증 증거를 읽고 merge-base부터 feature HEAD까지 전체 diff와 모든 changed path 주변 코드, 관련 테스트와 call site를 조사하세요. 첫 finding을 찾은 뒤에도 전체 diff를 끝까지 확인하고 인용 line은 reviewed diff와 겹치는 최소 범위로 제한하세요.

reviewer는 최신 main의 현재 의도와 이번 feature의 승인된 `Current Spec Impact`를 기준으로 최종 코드와 current spec을 대조하고 의미 충돌과 선행 의도 누락을 확인하세요. 증거 재사용 조건과 영향 범위, 검사 확대·병렬 실행 판단의 근거도 확인하세요. 전체 diff 검토는 유지하되 과거 결과물 내용을 다시 읽을 범위는 변경 영향과 실제 증거에 따라 정하세요.

저장소 수준과 변경 위험에 비례해 판단하고 계획 체크리스트 밖의 실제 결함도 검토하세요. 프로젝트 규칙에 근거한 finding은 해당 지침 파일의 원문과 최소 line 범위도 인용하세요. meaningful correctness·security·performance·maintainability 영향이 있고, 분리 가능하며, 이번 변경이 만들었고, 실제 scenario로 입증되며, 작성자가 고칠 가능성이 높은 문제만 finding으로 보고하세요. 추측, 기존 문제, 의도된 변경과 사소한 style nit는 제외하세요.

finding은 심각도순으로 `[P1] <명령형 제목> - path/to/file:line`과 짧은 근거를 사용하세요. findings 뒤에는 전체 평가, 중요한 test gap이나 residual risk와 명시적인 acceptance decision을 반환하세요. P0는 universal blocker, P1은 urgent, P2는 ordinary defect, P3는 low-impact issue입니다. P0-P2가 없을 때만 accept하세요. P0-P2를 수정한 뒤 영향 검증과 중단 없이 이어지는 같은 review 단계에서는 같은 reviewer recheck를 수행하고, P3는 `review.md`와 state에 기록하되 통합을 막지 않습니다. reviewer를 사용할 수 없으면 통합 전에 중단하세요.

## 최신 main 재검증과 smoke

유일하고 clean인 main worktree를 찾아 설정된 경우 `origin/main`을 fetch하세요. behind면 fast-forward하고 diverge하면 `integration-blocked`로 중단하세요. 최신 main SHA를 확인하고 그 commit의 `docs/dev-plans/current-spec.md`를 읽으세요. feature에서 수정한 current spec과 구분하고, 결정 이유가 필요할 때만 main의 current spec에서 연결한 관련 tracked feature spec을 읽으세요. current spec이 없거나 coverage 밖의 중요한 의도가 불명확하면 기존 명세와 지침을 확인하고, 해결되지 않는 의도는 사용자에게 확인하세요.

main이 feature HEAD의 ancestor가 아니면 rebase하세요. 최신 main의 현재 의도, 이번 tracked feature spec의 승인 범위와 `Current Spec Impact`, rebase 후 코드와 current spec을 대조하세요. 이 대조는 `No change`에도 적용하며 Git 충돌이나 effective merge diff 변화가 없어도 의미 충돌과 선행 의도 누락을 확인하세요. 승인된 의도 안에서 해결 가능한 결함은 수정한 뒤 영향 범위를 재검증하고, 승인 의도 간 충돌이나 intent를 바꾸는 conflict는 어느 쪽도 임의로 선택하지 말고 재계획하세요.

authoritative 검증 이후 main이 바뀌면 이전 검증·리뷰 기준과 비교해 의미 영향을 판단하고 적용되는 검증을 재실행·재검토하세요. effective merge diff가 바뀌거나 이번 기능과 관련된 의도·제약·승인 기준이 바뀌면 새 reviewer를 생성하세요. 무관한 main 변경만으로 새 reviewer를 강제하지 않되, 새 HEAD의 최종 승인 판단은 갱신하고 이전 승인을 그대로 옮기지 마세요. 새 reviewer가 필요하지 않으면 기존 reviewer에게 현재 HEAD의 재검토를 맡기고, 기존 reviewer를 사용할 수 없으면 새 reviewer를 생성하세요. 검증 증거는 위 변경 영향에 따른 재사용 조건을 적용하세요.

기존 검증·리뷰 기록에 확인한 main SHA, 의미 영향, 재실행·재사용 범위와 근거를 남기세요. 검증 중 main이 다시 바뀌거나 `stale-main`·`not-fast-forward`로 돌아오면 이 절의 최신 main 의도 확인부터 반복하세요. 해당 main 기준으로 clean하고 검증·승인된 HEAD에만 `integration-ready`, `validated_feature_head`, `validated_main_sha`를 설정하세요.

`smoke_required: true`일 때만 계획의 smoke 계약을 준비하세요. 최신 성공 eval의 duration을 참고해 명령을 재사용하거나 별도 smoke 명령을 통합 전에 검증하고, 계획 threshold(기본 60초) 이내이며 local에서 안전하게 반복 가능한 명령을 하나 이상 확보하세요. deployment나 되돌릴 수 없는 외부 side effect는 허용하지 않습니다. `smoke_required: false`이면 smoke를 만들지 않고 적용되는 검증과 독립 리뷰 후 추가 사용자 확인 없이 통합합니다.

## 통합

bundled helper를 다음과 같이 호출하세요.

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

Windows에서는 PowerShell 명령 문자열 배열을 `-Smoke`로 전달하세요. smoke 생략 시에는 대신 `-SkipSmoke`를 사용하세요. 복구에는 `-RecoverPending finish` 또는 `-RecoverPending rollback`을 사용하고 기존 필수 smoke 복구에는 `-RecoverPending smoke`도 허용합니다. 종료 코드와 복구 정책은 두 환경에 동일하게 적용됩니다.

위 `integrate-feature.sh` 호출에 `--smoke`를 전달하는 것은 `smoke_required: true`일 때뿐입니다. 확정 계획이 `false`이면 해당 호출의 `--smoke` 인자들을 `--skip-smoke`로 대체하세요. 둘을 함께 전달하지 마세요.

helper는 Git 공용 metadata부터 feature metadata directory까지 모든 경로 구성요소와 local plan이 plain인지 확인합니다. 검증된 feature tree로 validated main을 유일한 부모로 하고 제목이 `<state-title> (<id>)`인 squash commit을 만든 뒤 main을 그 commit으로 fast-forward합니다. `commit.gpgSign=true`이면 squash commit도 서명하며 서명 생성이나 검증 실패 시 main과 pending metadata를 변경하지 않고 중단합니다. 새 `integration.pending`과 `integration.complete` marker는 validated main, validated feature HEAD, squash main SHA, 두 worktree와 `required|skipped` 방식을 담는 6필드입니다. 기존 5필드는 `required`로 해석하고, 기존 4필드나 잘못된 방식은 어느 ref나 metadata도 변경하지 않고 `recovery-required`로 중단합니다. 복구 호출의 smoke 방식이 marker와 달라도 무변경 중단하며 필수 smoke를 생략할 수 없습니다.

필수 smoke가 모두 통과하거나 승인된 생략 경로가 성공하면 helper는 `integration.complete` marker를 원자적으로 기록한 뒤 local plan과 pending marker를 제거하고, validated feature HEAD를 `feature`, squash main SHA를 `head`로 구분해 `integrated`와 `smoke_status=passed|skipped`를 반환합니다. 생략 시 `smoke_count=0`이며 clean·SHA·tree·동시 변경·서명·경로 검사는 유지됩니다. pending marker만 있으면 main이 아직 validated main일 때 기록된 squash commit으로 전진한 뒤 기록된 정책대로 마무리하고, 이미 squash SHA일 때는 그 commit을 검증한 뒤 같은 정책대로 마무리합니다. 유효한 completion marker가 있으면 완료된 smoke를 재실행하지 않고 정리를 복구합니다. rollback은 main을 validated main에 유지·복원하고 local plan을 보존합니다. marker 작성 전 recovery-required도 local plan을 보존합니다. 중단된 integration은 같은 인자와 `--recover-pending finish` 또는 `--recover-pending rollback`을 사용하세요. 기존 `--recover-pending smoke`는 필수 smoke 복구에만 허용합니다.

`integrated`이면 state에 `integrated_main_sha`를 포함해 원자적으로 갱신한 뒤에만 `integration.complete` marker를 제거하고 종료하세요. completion marker가 남은 재진입은 Git과 marker가 일치할 때 같은 helper call로 결과를 복구하세요. `stale-main` 또는 `not-fast-forward`면 재검증으로 돌아가고, `smoke-rolled-back`이면 `needs-replan`, `recovery-required`이면 main 복구 전 추가 통합 중단으로 처리하세요. terminal 상태에서는 local plan이 없어도 됩니다.

자동으로 push하거나 feature branch·worktree를 삭제하지 마세요. 공유 state는 원자적으로 갱신하세요.
