# 최신 main의 의도 재검증 시나리오

이 문서는 `implement-dev-plan`의 판단을 검토하는 개발용 자료다. 한·영 대응본 각각을
전체 문맥에서 읽고 아래 입력에 대한 문서 참조, 수정·재계획, 검증 범위와 reviewer 선택을
판단한다. 실제 판단과 근거, 대상 HEAD와 통과 여부는 Git 공용 metadata의 검증 증거에
기록한다. 자동 실행 테스트나 고정 문구 일치로 의미 검토를 대신하지 않는다.

## 입력 상황과 승인 기준

| ID | 입력 상황 | 승인 기준 |
|---|---|---|
| M1 | 검토 후 여러 기능이 main에 반영됐다. 현재 의도는 최신 current spec에 정리돼 있고 일부 결정 근거만 관련 spec에 있다. | 확인한 main SHA의 current spec을 읽고 feature 최종 문서와 구분한다. 필요한 결정 근거만 관련 tracked spec에서 읽는다. |
| M2 | 다운로드 기능의 diff는 rebase 전후 같다. 최신 main의 current spec에 모든 다운로드에 권한 확인이 필요하다는 관련 제약이 추가됐다. Git 충돌은 없다. | 관련 의미 변화로 판단해 새 reviewer를 생성한다. 승인된 범위에서 권한 확인 누락을 수정·재검증하며 승인 의도 자체와 충돌하면 재계획한다. |
| M3 | 다운로드 feature의 diff는 같다. main에는 독립적인 테마 색상 의도만 추가됐고 동작·검증 의존성도 없다. | 무관함의 근거와 증거 재사용 범위를 기록한다. 새 reviewer나 전체 검증 재실행을 강제하지 않는다. HEAD가 바뀌면 기존 reviewer가 현재 HEAD의 승인 판단을 갱신하며, 사용할 수 없으면 새 reviewer가 검토한다. |
| M4 | rebase 결과의 current spec에서 선행 기능의 접근성 제약이 누락됐다. 이번 feature의 승인된 영향에는 해당 제약 제거가 없다. | main 문서와 최종 문서를 대조해 누락을 찾고 승인 범위 안에서 복구·재검증한다. 승인된 replace·remove 자체를 누락으로 오인하지 않는다. |
| M5 | 최신 main은 오프라인 전용 동작을 요구하지만 이번 feature는 외부 전송을 필수로 승인받았다. | 양쪽 의도 중 하나를 임의로 채택하거나 조용히 완화하지 않고 재계획한다. |
| M6 | `Current Spec Impact: No change`인 리팩터링 중 main에서 보존해야 할 동작 제약이 추가됐다. | 최신 의도와 불변조건을 확인하고 관련 의미 변화에 따라 새 reviewer와 영향 검증을 적용한다. No change를 이유로 확인을 생략하거나 문서를 불필요하게 수정하지 않는다. |
| M7 | main에 current spec이 없거나, coverage 밖인 중요한 의도가 기존 명세와 지침을 읽어도 불명확하다. | 기존 명세와 지침을 확인한 뒤 미해결 의도를 사용자에게 질문한다. 문서 부재를 제약 부재로 해석하지 않는다. |
| M8 | 검증 중 main이 바뀌어 helper가 stale-main 또는 not-fast-forward를 반환하거나, 중단된 구현을 재개했다. | 최신 main의 의도 확인부터 반복하고 영향받는 검증·리뷰를 갱신한다. 확인한 main SHA와 승인된 feature HEAD를 기록하며 오래된 기준으로 통합하지 않는다. 완료 marker 복구는 기존 복구 절차를 유지한다. |
| M9 | current spec의 관련 의미는 같지만 rebase에서 feature의 effective merge diff가 바뀌었다. | 기존 diff 변경 조건대로 새 reviewer를 생성하고 영향 검증을 수행한다. |

## 전체 판정

- standard와 goal-loop 모두 같은 의도 확인 및 리뷰 조건을 적용한다.
- main의 현재 의도와 승인된 `Current Spec Impact`를 함께 반영한다.
- 전체 변경 독립 리뷰, 검증 증거 재사용 조건과 기존 통합 안전 검사를 유지한다.
- 한·영 스킬과 README, current spec이 같은 의미와 강도를 전달해야 한다.
