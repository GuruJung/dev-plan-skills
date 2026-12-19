---
name: save-dev-plan
description: 명시적인 "$save-dev-plan" 요청이나 같은 대화에서 승인된 create-dev-plan 인계에만 최신 검토 계획을 저장합니다.
---

# 개발 계획 저장

별도 요청이 없으면 사용자 언어를 사용하세요. 명령, 경로, 식별자, enum과 키는 보존하세요.

## 권한과 원문 확인

명시적인 `$save-dev-plan` 호출은 저장 전용입니다. 자동 구현에는 같은 대화에서 검토한 최신 `$create-dev-plan` 문서에 대한 사용자의 `@Plan` 구현 선택이나 명확한 구현 요청이 필요합니다. 저장 전용이 우선합니다. 댓글, 일반적인 동의, `done`과 다음 필수 메타데이터로는 실행을 승인할 수 없습니다.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

이 대화에 최종 요약과 전체 문서 링크가 있어야 합니다. 같은 Page와 관련 댓글 또는 같은 Markdown 파일을 다시 읽고 검토한 전체 원문이나 확인된 리비전과 대조하세요. 중요한 변경, 다시 열린 결정이나 누락은 `$create-dev-plan`에서 재검토하고 새 요청을 받으세요. 문서의 동일성이나 내용이 불확실하면 쓰지 말고 중단하세요. 요약으로 복원하지 마세요.

자동 인계일 때만 쓰기 전에 이 스킬 기준 `../implement-dev-plan/SKILL.md`를 읽고 `name: implement-dev-plan`을 확인하세요. 없거나 잘못됐으면 중단하세요. 설치하거나 다른 곳을 찾지 마세요.

## 계획 검증

Page의 첫 YAML 블록에서 frontmatter를 읽으세요. 아래 필드와 검토한 값, `plan_path: <git-common-dir>/dev-plan-workflow/plans/<id>/plan.md`, 인계 정보와 완성된 두 섹션을 요구하세요.

- `Tracked Feature Spec`에는 의도, `Current Spec Impact`, 사용자 결정과 의미 중심 승인 기준이 필요합니다.
- `Local Implementation Plan`에는 접근법, 순서, 검증 방법과 두 boolean의 근거가 필요합니다. eval이 필요하면 명령과 성공 조건, smoke가 필요하면 안전한 로컬 명령과 시간 한도를 요구하세요. 불필요한 계약과 비활성 smoke 한도는 빼세요. 필수 검사는 유지하세요.
- `goal-loop`에는 지속할 목표와 보호 기준, 목표문과 승인된 수치 예산을 담은 로컬 `Goal Contract`가 필요합니다.

## 저장 위치 확정

Git 메타데이터나 추적 명세에 접근하기 전에 이 스킬의 `scripts/check-path.sh ROOT RELATIVE MODE`(Bash) 또는 `scripts/check-path.ps1 ROOT RELATIVE MODE`(PowerShell)를 실행하세요. ROOT는 Git 공용 디렉터리 또는 등록된 작업 트리의 물리적 절대 경로, 나머지는 계약에 따른 상대 경로를 사용하세요. 기존 경로는 `dir` 또는 `file`, 신규 생성은 `new`, 선택 경로는 `probe-dir` 또는 `probe-file`(`present` 또는 `missing`)로 검사하세요. 실패하면 중단하세요. 경로 구성 전 ID가 `^[0-9]{8}-[a-z0-9][a-z0-9-]*$`와 일치해야 합니다. 목록 조회 전 상위 경로부터 검사하고 추적 명세와 임시 저장 파일을 포함한 각 후보와 산출물도 검사하세요.

1. 저장이 중단됐더라도 `<git-common-dir>/dev-plan-workflow/plans/`에서 제안 ID와 숫자 접미사 후보, 이 대화에서 이 계획을 저장했다고 보고한 ID를 확인하세요.
2. 완전히 일치하는 후보가 하나일 때만 재사용하세요. ID를 포함한 필드와 경로만 정규화하세요. schema-v2 상태, ID, 경로, 유형, 두 boolean, 임시 또는 커밋된 명세와 로컬 계획을 아래 방식으로 분리한 검토안과 대조하세요. 종료 상태나 유효한 `integration.complete`가 있을 때만 계획 파일이 없어도 상태·명세·이번 검토안으로 동일성을 확인할 수 있습니다.
3. 여러 후보가 일치하거나 보고한 ID가 불일치하거나 경로가 잘못됐거나 검증 정책의 필드가 일부 없거나 boolean이 아니거나 계획과 상태가 다르면 복구를 위해 중단하세요. 명시적 승인 없이 덮어쓰지 마세요.
4. 일치하는 후보가 없고 메타데이터, 추적 명세, 브랜치나 작업 트리가 충돌하면 `-2`, `-3` 등을 붙이세요. ID를 포함한 모든 필드와 경로를 일관되게 갱신하세요.

## 원자적 저장

`plans/` 아래 고유한 임시 디렉터리에 BOM 없는 UTF-8과 LF로 쓰세요. 검토한 각 섹션은 그대로 복사하고 각자의 frontmatter를 붙이세요. 두 boolean과 해당 시간 한도 등 확정된 값을 반영하세요.

`spec.md`에는 `Tracked Feature Spec`만 넣으세요.

```yaml
---
feature_id: <id>
title: <title>
feature_type: <standard-or-goal-loop>
current_spec_path: docs/dev-plans/current-spec.md
---
```

`plan.md`에는 `Local Implementation Plan`만 넣으세요.

```yaml
---
feature_id: <id>
title: <title>
feature_type: <standard-or-goal-loop>
base_branch: main
spec_path: docs/dev-plans/specs/<id>/spec.md
current_spec_path: docs/dev-plans/current-spec.md
eval_required: true
smoke_required: true
smoke_threshold_seconds: 60
---
```

`state.json`을 초기화하세요.

```json
{
  "schema_version": 2,
  "id": "<id>",
  "title": "<title>",
  "feature_type": "<standard-or-goal-loop>",
  "eval_required": true,
  "smoke_required": true,
  "status": "planned",
  "base_branch": "main",
  "branch": "feature/<id>",
  "worktree": null,
  "spec_path": "docs/dev-plans/specs/<id>/spec.md",
  "current_spec_path": "docs/dev-plans/current-spec.md",
  "created_at": "<ISO-8601>",
  "updated_at": "<ISO-8601>",
  "last_checkpoint": null,
  "validated_feature_head": null,
  "validated_main_sha": null,
  "integrated_main_sha": null,
  "last_failure": null,
  "remaining_p3": [],
  "goal": null
}
```

`goal-loop`에서는 다음과 같이 `goal`에 승인된 목표문, 예산과 기준선을 반영하세요. 선택하지 않은 한도는 null로 두세요.

```json
{
  "objective": "<approved-native-objective>",
  "native_status": "not-started",
  "budgets": {
    "max_iterations": null,
    "max_wall_time_seconds": null,
    "token_budget": null
  },
  "iterations_used": 0,
  "elapsed_seconds": 0,
  "baseline_metric": null,
  "best_metric": null,
  "best_checkpoint": null,
  "last_measurement": null,
  "stop_reason": null
}
```

세 파일을 검토안과 대조한 뒤 임시 디렉터리를 사용하지 않은 목적지로 원자적으로 이름 변경하세요. 실패하면 자신의 임시 디렉터리만 정리하세요. 저장 중에는 작업 트리, 브랜치, 인덱스를 변경하거나 구현, 테스트, 커밋, push하지 마세요.

## 마무리

- 저장 전용이면 ID, 임시 명세와 계획 경로, 최종 `spec_path`와 수동 명령 `$implement-dev-plan <id>`를 알리고 종료하세요.
- 승인된 인계는 저장 성공이나 재사용 검증 직후 확인한 형제 스킬 `$implement-dev-plan`에 확정 ID로 한 번만 위임하세요. 안전상 중단 조건을 유지하고 다시 확인받지 마세요. 이미 인계했으면 상태를 보고하세요. 실패, 불일치나 복구 대기 중에는 시작하지 마세요.
