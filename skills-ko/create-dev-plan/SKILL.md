---
name: create-dev-plan
description: 지속 기능 명세와 로컬 구현 계획을 분리한 표준 또는 네이티브 목표 루프 개발 계획을 인터뷰하고 승인된 저장 후 구현 handoff와 함께 작성합니다. 인터뷰에는 @Plan을 사용합니다. 사용자가 "$create-dev-plan"을 명시적으로 호출한 경우에만 사용합니다.
---

# 개발 계획 만들기

사용자가 다른 언어를 명시적으로 요청하지 않는 한 질문, 상태 안내, 서술형 산출물에는 사용자의 현재 대화 언어를 사용하세요. 명령, 식별자, 경로, enum 값, YAML/JSON 키는 원형을 유지하세요.

실제 실행 환경에 맞는 eval 및 smoke 명령을 명시하세요. Linux와 macOS에서는 Bash, Windows에서는 PowerShell을 사용하고 Windows에 Git Bash나 WSL이 있다고 가정하지 마세요.

## 이번 기능의 @Plan 시작

1. 이번 요청에서 OpenAI `@Plan`이 이미 진행 중이거나 함께 호출됐으면 해당 문서와 인터뷰를 이어가세요. 새 기능에서는 사용자가 기존 문서를 지정할 때만 재사용하세요. 설치 여부나 무관한 이전 언급만으로 계획이 시작됐다고 보지 마세요.
2. 그 외에는 호스트가 지원하면 이 대화에서 원래 요청으로 `@Plan`을 한 번 호출하세요. 결과가 불확실하면 기존 실행이나 문서가 있는지 먼저 확인하세요. 중복 실행이나 새 채팅을 시작하지 마세요.
3. 직접 호출 수단이 없으면 활성화된 공식 `plan:plan` 스킬을 자동으로 불러오세요. 호스트의 활성 스킬과 플러그인 목록(예를 들어 `skills/list`와 `codex plugin list --json`)에서 출처, 활성 상태와 실제 경로를 확인하세요. 이름 일치만으로 판단하지 말고 OpenAI 제공 여부를 검증하세요. `SKILL.md`와 소프트웨어 계획 및 해당 문서 형식 가이드를 포함해 필요한 상대 경로의 지침을 읽으세요. 이 대화에 적용하되 호스트 UI가 활성화됐다고 보고하지 마세요. 버전이나 홈 경로를 고정하거나 플러그인을 직접 활성화하거나 디렉터리 이름으로 캐시 사본을 고르지 마세요.
4. 호출 여부가 여전히 불분명하거나 공식 스킬이 없거나 비활성·모호하거나 필수 지침을 읽을 수 없으면 저장소 변경 없이 중단하세요. 원인과 공식 `@Plan` 및 `$create-dev-plan`을 함께 호출하는 재시도 방법을 안내하세요.

성공하면 추가 입력 없이 바로 현재 명세와 저장소 조사로 진행하세요. 조사, 인터뷰, 계획 문서 갱신과 최종 검토는 `@Plan`에 맡기세요. Page 또는 Markdown 문서 하나를 유지하세요. Markdown과 보조 자료는 작업 트리와 워크플로 메타데이터 밖에 두세요. 계획 중에는 계획 문서만 변경하세요. 실행 산출물 저장, 브랜치 생성과 구현은 하지 마세요.

## 인터뷰의 근거 확보

`docs/dev-plans/current-spec.md`가 있으면 현재 제품 의도를 확인하는 첫 문서로 읽으세요. 현재 작업과 관련되고 current spec에서 연결한 `docs/dev-plans/specs/*/spec.md`만 결정 이유를 확인할 때 읽으세요. current spec의 coverage 밖인 의도는 코드에서 추정하지 말고 필요한 경우 사용자에게 확인하세요.

관련 코드와 테스트로 실제 동작을 확인하세요. 새 복제본에서 계획할 때 이전 Page를 요구하지 마세요.
조사 후 기능 유형을 판별하세요.

- `standard`: 의미 중심 승인 기준이 있는 한정된 구현
- `goal-loop`: 측정 가능한 목표를 향해 구현 또는 튜닝을 반복

유형이 명확하면 직접 선택하고 짧게 알린 뒤 해당 인터뷰로 진행하세요. 조사 후에도 불명확할 때만 `standard`와 `goal-loop` 중 하나를 선택하게 하세요. 표시 레이블은 대화 언어로 현지화하되 내부 값은 유지하고, 가능한 경우 구조화된 사용자 입력 도구를 사용하세요. 다른 유형을 제시하지 마세요.

아래 유형별 지시는 추가로 확정해야 할 사항이며, 질문 범위를 해당 항목으로 제한하지 않습니다.

## 지속 의도와 실행 정보 분리

각 요구사항과 결정을 다음 기준으로 분류하세요.

- 구현을 전부 교체해도 지켜야 하는 목표, 관찰 가능한 동작, 공개 계약, 비범위, 제약, 실패·복구 기대, 결정 이유와 의미 중심 승인 기준은 `Tracked Feature Spec`에 둡니다.
- 현재 코드에서 조사한 파일·심볼·내부 흐름, 구현 순서, 실행 명령, checkpoint, 일회성 budget과 운영 절차는 `Local Implementation Plan`에 둡니다.
- 장기 의도가 아닌 실행 결정을 tracked spec에 넣지 말고, 구현 세부를 현재 의도처럼 표현하지 마세요.

## 표준 기능 인터뷰

확정한 의도를 두 산출물로 분리하고 아래의 검증 필요성을 판단하세요.

## 목표 루프 기능 인터뷰

지속 기능 명세에는 결과, metric과 unit, optimization direction, 수치 target과 tolerance, correctness·performance·quality guardrail, 허용·금지 변경과 호환성 제약을 확정하세요.

로컬 계획에는 재현 가능한 baseline과 measurement 명령, 성공 해석, 최대 iterations·wall-clock duration·token budget 중 적어도 하나, best-so-far 비교와 checkpoint 규칙, 동률 tie-breaker, 보고·중단·재계획 조건을 확정하세요. 별도의 최종 eval과 통합 후 smoke는 아래 기준으로 필요성을 각각 판단하되 목표·guardrail 측정은 유지하세요.

예상 평가 비용을 조사해 구체적인 budget 선택지를 추천하세요. 사용자가 응답하지 않았을 때 기본값을 임의로 고르지 말고 적어도 하나의 수치 budget을 명시적으로 승인받으세요. 사용자가 token 수를 승인한 경우에만 네이티브 token budget을 포함하세요.

4,000자 이하의 native goal objective를 작성하세요. 결과, metric target, 제약, 검증과 앞으로 저장될 로컬 plan 경로를 포함하되 상세 실험 지침은 계획에 두세요.

다음 checkpoint 정책을 사용하세요.

- 깨끗한 baseline commit에서 시작
- guardrail을 통과한 개선만 best-so-far commit으로 보존
- 모든 실험 결과 기록
- 실패하거나 더 나쁜 agent 소유 실험은 best checkpoint로 복원
- 예기치 않은 사용자 또는 동시 변경은 버리지 않고 중단

native goal은 target과 guardrail이 검증되면 끝납니다. 독립 리뷰와 통합은 이후 `$implement-dev-plan` 단계입니다.

## 검증 계약과 리뷰 준비

eval과 통합 후 smoke의 필요성을 각각 판단하세요. 적용되는 저장소 필수 검사, 변경의 실제 위험과 실행 가능한 검증의 유용성을 근거로 local plan에 `eval_required`와 `smoke_required`를 boolean으로 명시하고 필요성·생략 이유를 짧게 기록하세요. 중요한 불확실성만 사용자에게 질문하세요.

- `eval_required: true`이면 실행 가능한 명령과 성공 조건을 확정합니다. `false`이면 별도 eval 계약을 요구하지 않되 의미 중심 승인 기준과 적절한 수동·의미 검증 방법을 남깁니다. 형식적인 명령을 만들지 않습니다.
- `smoke_required: true`이면 local에서 안전하게 반복할 수 있고 deployment나 되돌릴 수 없는 외부 side effect가 없는 명령과 기준 시간(기본 60초)을 확정합니다. eval 명령을 재사용하거나 별도 명령을 정하고, 기준 시간 내 실행을 검증하거나 합리적으로 예상합니다. 빠른 eval의 존재만으로 smoke를 의무화하지 않습니다.
- `smoke_required: false`이면 `smoke_threshold_seconds`와 smoke 계약을 생략합니다. 적용되는 검증과 독립 리뷰 후 추가 사용자 확인 없이 통합·완료합니다.

계약 생략은 저장소 필수 검사를 면제하지 않습니다. 검사 실패나 환경 부족을 불필요한 계약으로 바꾸어 통과시키지 마세요. 실행 중 중요한 위험이 발견되면 필요성을 다시 판단하세요.

두 기능 유형 모두 적용되는 `AGENTS.md`, override와 연결된 리뷰 문서를 확인하세요. 정확성·보안·성능·유지보수성, 기존 동작의 회귀, 관련 호출부와 경계 사례 중 이번 변경에 관련된 제약·불변조건·위험을 spec 승인 기준과 local 검증 방법에 연결하세요. 내장 리뷰의 출력 JSON, finding 작성법이나 우선순위 표기 규칙을 계획에 복사하지 마세요. 구현 후 독립 리뷰는 계획 체크리스트에 한정하지 않고 전체 변경을 검토합니다.

## 변경 영향에 따른 검증과 자원 계획

두 기능 유형 모두 검증 범위를 변경 영향에 맞추세요. 결과 생성, 판정 기준, 입력 데이터와 실행 환경의 영향을 구분하고 파일이 그대로인지와 현재 기준에서 유효한지를 별도로 판단하세요. 자원 할당 변경만으로 과거 결과물 내용을 전수 검사하도록 계획하지 마세요.

누적 결과물이 있으면 local plan에 증거 재사용 조건, 영향 범위별 재검사와 전수 검사 확대 조건을 정하세요. 저위험 변경에서 이전에 검증한 완료 결과물의 기준이 여전히 유효하고 기록된 경로·크기·수정 시각이 같으면 별도 확인 없이 증거를 재사용할 수 있습니다. 이는 내용 동일성의 증명이 아닙니다. 작성 중인 파일, 비교 기록 부재, 신뢰하기 어려운 수정 시각이나 손상 징후에는 이 가정을 적용하지 마세요. 기록 부재만으로 불필요한 전수 검사를 요구하지 말고 필요한 증거를 확보할 범위를 정하세요. 판정 기준 변경에는 충분한 기존 측정값을 재사용할 수 있는지, 생성 로직 변경에는 과거 결과에도 새 요구사항이 적용되는지 판단하세요.

검증 비용을 고려해 독립 검사는 승인된 CPU·메모리·I/O 한도 내에서 병렬 수행하도록 계획하고, 부적절하면 이유를 남기세요. 누적 결과물이나 복수 자원을 다루면 검증 자원 한도와 제어 단위를 local plan에 명시하세요. 재사용할 증거·메타데이터 기록과 중단 후 재개 방식을 대상 프로젝트에 맞추되 새 공용 형식을 강제하지 마세요. 해당 상황이 없는 작업에 이런 관리 절차를 추가하지 마세요.

자원을 할당할 때는 호스트와 자원 종류별로, 개별 GPU 제어가 필요하면 장치 식별자까지 구분해 할당·중지·재개 상태를 독립 관리하도록 계획하세요. 한 단위의 변경이 다른 단위의 할당량·활성 상태를 자동 변경해서는 안 됩니다. 별도 프로세스는 필수가 아닙니다. 중지 기본값은 해당 자원의 신규 배정 중단 후 실행 중 작업의 완료 대기이며, 즉시 반환 요청은 안전한 중단·checkpoint·재배정 가능성을 따로 판단합니다. 실제 공유 의존성으로 영향이 불가피하면 그 범위와 필요한 조치를 명시하고 검증 작업에도 같은 할당 경계를 적용하세요.

저장소 필수 검사, 명시적인 내용 전수 검사 계약, 목표·guardrail 측정과 전체 변경의 독립 리뷰를 유지하세요. 기존 계약의 변경은 명시적으로 합의하고, 실제 실행과 증거 재사용을 구분해 보고하도록 계획하세요.

## Current Spec 영향 확정

`Tracked Feature Spec`의 `Current Spec Impact`에 `docs/dev-plans/current-spec.md`에서 추가, 교체 또는 제거할 현재 의도를 정확히 기록하세요. current spec이 없으면 새 체계 이후의 결정만 다룬다는 coverage와 이번 기능의 현재 의도로 최초 파일을 만드는 내용을 포함하세요.

`Current Spec Impact`가 `add`, `replace`, `remove` 중 하나이면 current spec의 기존 내용을 포함한 전체 서술 언어를 tracked feature spec의 주된 서술 언어와 맞추도록 계획하세요. frontmatter, code block, 명령, 경로, 식별자, enum 값과 YAML/JSON 키는 언어 판별에서 제외하고 번역하지 마세요. 주된 서술 언어가 명확하지 않으면 current spec 언어를 사용자에게 확인하세요. 기존 current intent, coverage와 결정 근거의 의미를 보존하고 일부만 번역한 혼합 언어 문서를 만들지 마세요.

순수 리팩터처럼 현재 의도가 변하지 않으면 `No change`와 보존할 불변조건을 명시하세요. 이 경우 feature spec과 current spec의 언어가 달라도 번역하지 말고, 내용이 달라지지 않는데 provenance나 timestamp만 갱신하도록 계획하지 마세요.

## 계획 확정

기능 제목으로 `YYYYMMDD-<slug>`를 생성하세요. `<git-common-dir>/dev-plan-workflow/plans/`, main worktree의 `docs/dev-plans/specs/<id>/spec.md`, branch와 등록된 worktree를 읽기 전용으로 조사하고 충돌하면 `-2`, `-3` 등을 붙이세요.

최종 frontmatter에서는 `standard` 또는 `goal-loop`만 허용하세요.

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

위 boolean은 예시이므로 각각 판단한 값으로 대체하고 smoke가 불필요하면 threshold를 빼세요. 신규 계획에는 두 boolean을 모두 명시하세요.

계획에 다음 두 최상위 섹션을 포함하세요.

1. `Tracked Feature Spec`: 요약, 요구사항과 비범위, `Current Spec Impact`, 사용자 결정 사항, 승인 기준
2. `Local Implementation Plan`: 구현 접근법, 작업 순서, 검증 필요성·방법, 필요한 계약과 실행 관련 결정

모든 계획의 tracked spec에 현재 대화 언어로 `사용자 결정 사항` 또는 `User Decisions`를 포함하세요. 결정 주제, 사용자가 선택한 내용, 사용자가 밝힌 이유나 tradeoff와 적용 범위를 기록하세요. 이유가 없으면 만들어내지 말고 `명시되지 않음`에 해당하는 표현을 사용하세요. 저장소 사실과 agent 기본값은 사용자 결정으로 기록하지 마세요.

goal loop의 지속 target과 guardrail은 tracked spec에, native objective와 budget을 포함한 완전한 `Goal Contract`는 local plan에 포함하세요.

## 최종 검토와 인계

`@Plan`이 구현 승인을 묻기 전에 조사를 마치고 저장에 필요한 모든 결정을 확정하세요. 위 frontmatter와 두 섹션 전체를 같은 문서에 넣으세요. 최상위 제목은 `Tracked Feature Spec`과 `Local Implementation Plan`을 정확히 유지하세요. Page는 첫 YAML 코드 블록에 frontmatter를 두세요. 대조를 위해 검토한 원문이나 검증 가능한 리비전 참조를 이 대화에 유지하세요. 요약으로 원문을 대체하지 마세요.

필수 필드를 모두 확인한 후에만 `@Plan`의 최종 요약과 전체 문서 링크를 제시하세요. 이때부터 저장할 수 있습니다. 플러그인의 승인 질문 전에 저장 전용 선택지(`$save-dev-plan`)와 구현 승인 범위를 안내하세요. 승인은 이 계획의 저장, 브랜치와 워크트리 생성, 구현, 평가, 독립 리뷰와 로컬 통합까지 포함합니다.

이 대화의 최신 검토안에 대해 사용자가 구현을 선택하거나 직접 명확히 구현을 요청한 경우에만 자동 인계를 허용하세요. 실행 전에 문서와 댓글을 다시 확인하거나 Markdown을 다시 읽으세요. 중요한 변경이나 다시 열린 결정이 있으면 검토로 돌아가세요. 문서의 동일성이나 내용을 확인할 수 없으면 중단하세요. 개별 사항에 대한 동의, `done` 상태나 marker만으로는 실행 권한이 생기지 않습니다.

사용자가 `$save-dev-plan`을 명시적으로 요청하면 계획을 마무리하고 저장만 하세요. 구현을 승인하면 먼저 `$save-dev-plan`에 위임하세요. 저장에 성공하거나 기존 저장물의 재사용을 검증한 뒤에만 이 스킬이 확정된 ID로 `$implement-dev-plan`에 추가 확인 없이 한 번 위임할 수 있습니다. 직접 구현하지 마세요. 자동 인계가 불가능하면 명시적으로 저장한 뒤 보고된 ID로 `$implement-dev-plan <id>`를 실행하는 방법을 안내하세요. 저장 실패나 불일치를 먼저 해결하세요.
