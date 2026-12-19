# 현재 개발 의도

## 적용 범위

이 문서는 2026-08-30 이후 `docs/dev-plans/specs/` 아래의 기능 명세가 도입하거나 수정한
현재 의도에 대해서만 기준이 된다. 이 문서에 없다는 이유로 적용 범위 밖의 제약이
취소되지는 않는다.

## GitHub 저장소 운영

- 공개 저장소는 `GuruJung/dev-plan-skills`이고 기본 브랜치는 `main`이다.
- 개인 이메일과 홈 경로가 포함된 이전 이력은 별도 비공개 저장소
  `GuruJung/dev-plan-skills-private-archive`에 보관한다. 공개 이력은 GitHub
  `noreply` 이메일과 개인 정보가 없는 경로를 사용한다.
- `main`에 직접 push할 수 있다. 모든 변경은 최신 `main`을 기준으로 `Validation`과
  `Secret scan` 검사를 통과해야 하며 선형 이력을 유지한다. 관리자에게도 같은 보호를
  적용하고 강제 push와 브랜치 삭제를 금지한다.
- PR을 사용하는 경우에는 병합 전에 대화를 해결한다. 필수 승인 리뷰 수는 0이다.
- 이 GitHub 정책은 스킬의 로컬 통합 동작과 자동 push 금지 경계를 변경하지 않는다.

결정 근거는 [main 직접 push 허용](specs/20261213-allow-direct-main-push/spec.md)에 있다.

## 개발 계획 산출물

- 최종 검토에는 `@Plan`의 Page 또는 Markdown 문서 하나를 사용한다. 기존 YAML 필드와
  `Tracked Feature Spec`, `Local Implementation Plan` 두 최상위 섹션을 모두 갖춘다.
  전체 문서는 Git에 자동으로 남지 않으며 로컬 계획 정리 후에도 Page에는 내용이 남을 수 있다.
- 기능 계획은 지속되는 `Tracked Feature Spec` 내용과 폐기 가능한
  `Local Implementation Plan`을 분리한다.
- 기능 명세는 `docs/dev-plans/specs/<id>/spec.md`에서 추적하며 변경 의도, 사용자 결정,
  결정 이유와 의미 중심 승인 기준을 보존한다.
- 이 파일은 현재 유효한 의도만 담는다. 시간순 기록을 누적하지 않고 폐기된 문장을
  교체하거나 제거한다.
- 로컬 계획은 `<git-common-dir>/dev-plan-workflow/plans/<id>/plan.md`에 추적되지 않은
  상태로 유지하며 통합과 적용되는 사후 검증의 성공을 완료 marker로 기록한 뒤에만 삭제한다.
- source code와 tests는 실제 동작의 source of truth이다. 이 문서는 명시된 적용 범위
  안에서 의도의 기준이다.

## 워크플로

- `$create-dev-plan`은 같은 기능에서 진행 중이거나 사용자가 함께 지정한 공식 `@Plan`의
  문서와 인터뷰를 이어간다. 그 외에는 활성화된 OpenAI `plan:plan`의 지침과 필요한 가이드를
  자동으로 읽어 같은 대화에 적용한다. 출처·활성 상태·실제 경로나 필수 지침을 확인할 수
  없으면 저장소 변경 없이 중단하고 원인과 재시도 방법을 안내한다.
- 두 경우 모두 추가 입력 없이 원래 요청으로 조사를 시작하고 최종 검토까지 `@Plan` 지침을
  따른다. 이 파일로 현재 의도를 먼저 확인한 뒤
  코드와 테스트를 조사한다. 결정 이유가 필요할 때만 여기서 연결한 관련 기능 명세를 읽는다.
  이전 Page가 없는 새 복제본에서도 완료된 기능의 의도와 근거를 확인할 수 있어야 한다.
- 계획 중에는 저장소와 실행 상태를 변경하지 않는다. 프로젝트별 리뷰 지침과 변경에 관련된
  정확성·보안·성능·유지보수성, 회귀·경계 사례를 승인 기준과 검증 방법에 반영한다.
- eval과 smoke의 필요성은 저장소 필수 검사와 실제 위험·유용성에 따라 각각 판단하고
  이유를 기록한다. 계약이 없어도 의미 중심 승인 기준, 적절한 검증과 독립 리뷰를 유지한다.
  검사 실패나 환경 부족을 계약 생략으로 통과시키지 않는다. smoke가 불필요하면 추가
  사용자 확인 없이 통합·완료한다. 목표 루프의 목표·guardrail 측정과 예산은 유지한다.
- standard와 goal-loop 모두 검증 범위를 변경 영향에 맞춘다. 저위험 변경에서 이전에
  검증한 완료 결과물의 기준이 유효하고 경로·크기·수정 시각이 기록과 같으면 별도 확인 없이
  증거를 재사용할 수 있다. 메타데이터 일치를 내용 동일성의 증명으로 표현하지 않으며,
  작성 중·비교 기록 부재·신뢰하기 어려운 수정 시각·손상 의심에는 이 가정을 적용하지 않는다.
- 파일의 변경 여부와 현재 기준의 유효성을 구분한다. 변경·누락·의심 파일과 의존 결과부터
  검사하고 전수 검사 확대에는 근거를 남긴다. 기준 변경은 충분한 기존 측정값으로 재평가할
  수 있으며 생성 로직 변경은 과거 결과에도 새 요구사항이 적용되는지 판단한다.
- 누적 결과물의 검증 증거와 메타데이터를 남겨 재개 시 재사용한다. 실제 실행과 재사용의
  출처·범위·근거를 구분하고, HEAD 변경 후 최종 검증 판단을 갱신한다. 과거 실행이나 review
  승인을 새 HEAD의 것으로 그대로 옮기지 않는다. 기록 부재만으로 불필요한 전수 검사를
  시작하지 않으며 해당 상황이 없는 작업에 별도 관리 절차를 강제하지 않는다.
- 독립 검사는 승인된 CPU·메모리·I/O 한도 내에서 병렬 수행하고 부적절하면 이유를 남긴다.
  필수 검사, 명시적 내용 전수 검사 계약, 목표·guardrail 측정과 전체 변경 독립 리뷰는 유지하며
  기존 계약 변경은 명시적으로 합의한다. reviewer도 증거 재사용과 검사 범위의 근거를 확인한다.
- 자원 할당·중지·재개는 호스트·종류별로, 필요한 경우 GPU 장치별로 독립 제어한다.
  한 단위 변경이 다른 단위의 할당량·활성 상태를 자동 변경하지 않으며 별도 프로세스를
  강제하지 않는다. 기본 중지는 신규 배정을 막고 기존 작업의 완료를 기다리며 요청과 실제
  반환을 구분한다. 즉시 반환은 안전한 중단·checkpoint·재배정 가능성을 판단한다.
  실제 공유 의존성이 있으면 영향을 밝히고 필요한 조치만 수행하며 검증에도 같은 경계를 적용한다.
- `$save-dev-plan`은 독립된 `spec.md`, `plan.md`와 schema-v2 `state.json`을 worktree나
  branch를 변경하지 않고 Git 공용 metadata에 원자적으로 저장한다.
- 필수 결정과 검증 계약, 두 섹션과 메타데이터가 완성되고 `@Plan`이 같은 대화에 최종 요약과
  원문 링크를 제시한 시점부터 저장할 수 있다. 저장 전 검토한 원문과 최신 문서·댓글을 대조한다.
  중요한 내용이 달라지거나 결정이 다시 열리면 재검토한다. 원문을 확인할 수 없으면 중단한다.
- 최신 검토안에 대해 사용자가 `@Plan`의 구현 선택지를 고르거나 직접 명확히 구현을 요청하면
  `$save-dev-plan`이 저장하거나 기존 저장물과의 일치를 검증한 직후 확정된 ID로
  `$implement-dev-plan`에 추가 확인 없이 한 번 위임한다. 댓글, 단순 동의, `done`이나
  인계 정보만으로 구현을 승인하지 않는다. 새 대화에는 자동 실행 권한을 넘기지 않는다.
- 검토 원문 링크와 현행 필수 항목이 있는 계획만 저장한다. 직접 호출한 `$save-dev-plan`은
  저장 전용이다. 승인된 인계에는 `continuation: implement-dev-plan`을 요구한다.
  저장 실패, 불일치나 복구 선택 대기 중에는 구현을 시작하지 않는다.
- 저장·재사용·구현·복구에서 계획 파일과 실행 상태에 접근하기 전에 스크립트로 경로를
  검증한다. 검증에 실패하면 대상을 변경하거나 다른 경로로 우회하지 않고 중단한다.
- `$implement-dev-plan`은 기능 명세만 승격하고 `Current Spec Impact`를 적용하며 로컬
  계획은 실행 산출물로만 사용한다.
- 직접 호출과 자동 인계 모두 메인 에이전트만 승인 범위, 작업 트리 준비, 공유 실행 상태,
  Git 작업, 체크포인트, 목표·예산, 최종 검증 판단, 리뷰 조율, 통합과 사용자 보고를 맡는다.
  독립적인 탐색·분석·검증은 필요할 때 위임할 수 있다.
- standard와 goal-loop 모두 계획 대화를 상속하지 않은 별도 구현자가 저장소 지침과
  승인된 명세·로컬 계획·현재 명세를 읽고 구현과 검증을 맡는다. 대화의 사본·요약을 넘기지
  않는다. 재개, 검사·리뷰 후 수정과 rebase 충돌 해결을 포함해 코드·테스트·문서·현재 명세의
  내용은 구현자만 편집한다. 불명확한 의도는 메인이 사용자에게 확인하고 필요하면 재계획한다.
- 기본 구현자는 한 명이다. 메인은 같은 기능 작업 트리와 승인 범위에서 독립적이고 편집
  영역이 겹치지 않는 작업에만 격리된 구현자를 추가한다. 병렬화만 불가능하면 한 명이 순차
  진행한다. 같은 작업 트리를 수정하는 목표 루프 실험은 순차 실행한다.
- 재배정, staging·커밋, 체크포인트 생성·복원, rebase, 최종 검증, 리뷰와 통합 전에는
  위임 결과를 모두 회수해 실제 변경과 대조하고 편집 종료를 확인한다. 구현자를 확보할 수
  없거나 격리·결과·편집 종료를 확인할 수 없으면 구현을 중단하고 기존 변경을 보존한다.
  메인은 원인과 보존 상태, 같은 기능 ID로 재개하는 방법을 알린다. 편집 없는 완료 보고나
  통합 복구에는 구현자를 만들지 않는다.
- 독립 리뷰는 구현에 참여하지 않은 리뷰어 한 명이 전체 변경을 읽기 전용으로 검토한다.
  구현자의 자체 점검으로 대신하지 않으며 기존 승인 조건을 유지한다. 리뷰 수정은 원래
  담당 구현자에게 먼저 맡긴다. 재사용할 수 없을 때만 이전 결과와 편집 종료를 확인한 뒤
  새 독립 구현자에게 맡긴다. 메인이 영향받은 검사를 다시 실행하고 같은 리뷰 단계에서는
  동일 리뷰어가 재검토한다.
- current spec에 의미 변경을 적용할 때는 기존 내용을 포함한 전체 서술 언어를 해당
  기능 명세의 주된 서술 언어와 맞춘다. `No change`인 기능은 언어 차이만을 이유로 이
  파일을 수정하지 않는다.
- 통합 전과 main 갱신 후 재검증, 미완료 구현 재진입에서는 최신 main의 current spec을 읽고
  이번 기능의 승인된 의도·`Current Spec Impact` 및 rebase 결과와 대조한다. Git 충돌이나
  diff 변화가 없어도 의미 충돌과 선행 의도 누락을 확인하며 `No change`에도 적용한다.
  결정 이유가 필요할 때만 current spec에서 연결한 관련 기능 명세를 읽는다.
- effective merge diff 또는 관련 의도·제약·승인 기준이 바뀌면 새 독립 reviewer가 검토한다.
  무관한 main 변경만으로 새 reviewer를 강제하지 않으며 새 HEAD의 최종 승인 판단은 갱신한다.
  승인 의도 간 충돌은 재계획하고, 수정·검증과 증거 재사용 범위는 변경 영향에 따라 정한다.
  확인한 main SHA와 의미 영향·검증 근거를 남기고 검증 중 main이 바뀌면 다시 확인한다.
- 독립 리뷰와 재검증을 통과한 기능은 검증된 main을 유일한 부모로 하고 검증된 feature
  tree를 그대로 담는 단일 squash commit으로 main에 통합한다. commit 제목은
  `<기능 제목> (<feature-id>)`이며 feature HEAD와 통합된 main SHA를 별도로 기록한다.
- 통합과 적용되는 사후 검증이 성공하면 로컬 계획을 삭제하기 전에 지속 completion marker를 기록한다.
  smoke 생략 경로도 중단 후 복구하며 기존 필수 smoke를 복구 중 생략할 수 없다.
  state를 terminal로 갱신한 뒤에만 marker를 제거한다.
- 현재 의도가 바뀌지 않는 기능도 보존할 불변조건과 승인 기준을 기능 명세에 기록하지만,
  provenance나 timestamp만을 위해 이 파일을 수정하지 않는다.

## 사용자 문서

- `README.md`는 영문 기본 문서이고 `README-ko.md`는 의미와 강도가 같은 한글 대응본이다.
  두 문서는 서로 연결되며 구조, 명령, 경로, 식별자와 제약을 동일하게 유지한다.
- 설치와 설치 확인, 빠른 시작, 세 스킬의 역할과 수동 흐름을 유지보수 상세보다 먼저
  설명해 스킬을 설치하고 사용하는 독자를 우선한다.
- 권장 흐름은 `$create-dev-plan` 단독 호출과 `@Plan` 최종 검토에서의 구현 승인이다.
  직접 저장만 하려면 최종 검토 후 `$save-dev-plan`을 호출하고, 나중에 구현하거나 재개하려면
  저장 결과로 받은 feature ID를 `$implement-dev-plan <feature-id>`에 전달한다.
- 계획 대화를 상속하지 않는 독립 구현자 요건과 격리 불가 시 중단, 변경 보존 및 같은
  기능 ID로 재개하는 방법을 안내한다.
- 구현은 검증된 결과를 로컬 `main`에 통합하지만 자동 push나 feature branch·worktree
  삭제는 수행하지 않는다는 실행 경계를 안내한다.
- 고정 언어 원본은 두지 않는다. 기존 tracked README 쌍 중 안전하게 원본을 정할 수 있는
  수정본을 기준으로 대응본을 번역하고, 원본 선정이 모호하거나 의미가 일치하지 않으면
  임의로 통합하지 않는다.

이 절들의 결정 근거는
[`20260830-separate-specs-and-local-plans`](specs/20260830-separate-specs-and-local-plans/spec.md)와
[`20260830-squash-merge-to-main`](specs/20260830-squash-merge-to-main/spec.md),
[`20260831-chain-save-and-implement`](specs/20260831-chain-save-and-implement/spec.md),
[`20260904-add-readme-skill-usage`](specs/20260904-add-readme-skill-usage/spec.md),
[`20260904-bilingual-user-focused-readme`](specs/20260904-bilingual-user-focused-readme/spec.md),
[`20260915-streamline-planning-and-optional-validation`](specs/20260915-streamline-planning-and-optional-validation/spec.md),
[`20260920-expand-implementation-delegation`](specs/20260920-expand-implementation-delegation/spec.md),
[`20261105-incremental-validation-resource-isolation`](specs/20261105-incremental-validation-resource-isolation/spec.md),
[`20261106-revalidate-latest-main-intent`](specs/20261106-revalidate-latest-main-intent/spec.md),
[`20261219-integrate-plan-plugin`](specs/20261219-integrate-plan-plugin/spec.md),
[`20261219-auto-load-plan-guidance`](specs/20261219-auto-load-plan-guidance/spec.md),
[`20261219-streamline-dev-plan-skills`](specs/20261219-streamline-dev-plan-skills/spec.md),
[`20261219-isolate-implementation-agents`](specs/20261219-isolate-implementation-agents/spec.md)에 있다.

## 실행 환경과 전역 설치

- Linux와 macOS는 Bash를 사용한다. macOS에서는 기본 Bash 3.2, Git, 시스템 Perl로
  실행한다. Windows에서는 Git과 Windows PowerShell 5.1 또는 PowerShell 7로 직접 실행한다.
- 세 환경에서 명세 승격, 통합, 배타 잠금과 실패 복구의 안전성을 동일하게 유지하고
  GitHub Actions로 각 운영체제의 동작을 검증한다.
- 에이전트는 전역 설치·갱신·검사·제거에 저장소의 공식 스크립트를 사용한다. 지정한
  위치가 없으면 기존 설치 위치를 유지한다. 여러 위치가 발견되면 사용자가 대상을
  선택하고, 첫 설치에는 `~/.agents/skills/`를 사용한다. 다른 스킬과 사용자 파일을 보존한다.

결정 근거는 [운영체제 호환성과 표준 설치](specs/20261213-cross-platform-dev-plan-workflow/spec.md)에 있다.
