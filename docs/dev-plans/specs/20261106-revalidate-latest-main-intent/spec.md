---
feature_id: 20261106-revalidate-latest-main-intent
title: 최신 main의 의도를 반영하는 재검증 절차
feature_type: standard
current_spec_path: docs/dev-plans/current-spec.md
---

### 요약과 요구사항

`implement-dev-plan`이 최신 main의 현재 의도를 확인하고, 이를 rebase 이후 구현·검증·독립 리뷰의 기준으로 반영하도록 한다. `standard`와 `goal-loop` 모두에 적용한다.

- 통합 전 최신 main의 `current-spec.md`를 읽는다. main 갱신에 따른 재검증과 중단 후 재진입에서도 같은 기준을 적용한다.
- 최신 main의 현재 의도, 이번 feature의 승인된 의도와 `Current Spec Impact`, rebase 결과를 대조한다. 충돌 없이 rebase되거나 feature diff가 같아도 의미상 충돌과 선행 의도 누락을 확인한다.
- 결정 이유가 필요할 때만 current spec에서 연결한 관련 tracked feature spec을 읽는다. current spec이 없거나 coverage 밖의 중요한 의도가 불명확하면 기존 명세와 지침을 확인하고, 해결되지 않는 의도는 사용자에게 확인한다.
- 승인된 의도 안에서 해결 가능한 구현 결함은 수정하고 영향 범위를 재검증한다. 최신 main과 이번 feature의 승인 의도가 충돌하면 어느 쪽도 임의로 선택하지 않고 재계획한다.
- effective merge diff가 바뀌거나 이번 기능과 관련된 의도·제약·승인 기준이 바뀌면 새 독립 reviewer를 생성한다. 무관한 main 변경만으로 새 reviewer 생성을 강제하지 않는다.
- 검증 증거의 재사용은 기존 영향 평가 규칙을 따른다. 이전 review 승인을 새 HEAD에 그대로 옮기지 않으며 전체 변경에 대한 독립 리뷰를 유지한다.
- 검증 도중 main이 다시 바뀌면 갱신된 기준으로 재평가한 뒤 통합한다.

이번 변경은 스킬 지침·문서·검증 시나리오에 한정한다. state schema, 통합 helper 인터페이스와 기존 통합 안전 검사는 유지한다.

### Current Spec Impact

`add`: `docs/dev-plans/current-spec.md`의 워크플로에 다음 현재 의도를 추가한다.

- 최신 main의 current spec을 읽고 승인된 feature 의도 및 통합할 결과와 대조한다.
- diff 변화와 별개로 관련 의도·제약·승인 기준 변화가 새 독립 리뷰를 요구한다.
- 승인 의도 간 충돌은 재계획하고, 수정·검증 범위는 변경 영향에 따라 정한다.

기존 의도·coverage·결정 근거를 보존하고 이번 feature spec을 근거로 연결한다. 문서 전체 서술은 feature spec과 같은 한국어로 유지하며 명령·경로·식별자는 보존한다.

### 사용자 결정 사항

| 주제 | 선택 | 이유·tradeoff | 적용 범위 |
|---|---|---|---|
| 재검증 기준 | 최신 main의 current spec을 다시 확인 | 여러 선행 feature가 반영된 현재 의도를 기준으로 판단하려는 요구 | main 갱신 후 재검토·재수정·재검증 |
| 새 reviewer 조건 | diff 변경 또는 관련 의도·제약·승인 기준 변경 | 권장안을 선택했으며 별도 이유는 명시하지 않음 | 최신 main 재검증 |
| 참조 지침 표현 | 읽어야 할 문서만 명시 | 불필요한 금지 문구는 생략하는 편이 낫다고 판단 | 스킬의 문서 참조 안내 |

### 승인 기준

- 여러 선행 feature가 적용됐어도 최신 current spec을 기준으로 판단하고 필요한 결정 근거만 추가로 읽는다.
- Git 충돌과 feature diff 변화가 없어도 관련 의도 변화가 있으면 새 독립 리뷰를 수행한다.
- 무관한 의도 변화에는 근거를 남기고 불필요한 전체 검증 반복을 피한다.
- 선행 의도 누락과 승인 의도 간 충돌을 구분해 각각 수정 또는 재계획한다.
- `Current Spec Impact: No change`도 최신 의도 확인을 생략하지 않는다.
- 한·영 지침과 사용자 문서가 같은 행동과 제약을 전달한다.
