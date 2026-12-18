---
name: save-dev-plan
description: 확정된 최신 지속 기능 명세와 로컬 구현 계획을 공유 Git metadata에 저장하고, 승인된 같은 대화의 `$create-dev-plan` handoff이면 구현까지 이어서 위임합니다. 사용자가 "$save-dev-plan"을 명시적으로 호출하거나 해당 handoff가 저장을 위임한 경우에만 사용합니다.
---

# 개발 계획 저장

확정된 기능 하나의 tracked spec과 local plan을 저장하세요. 명시적인 `$save-dev-plan` 호출은 저장 전용입니다. 승인된 `$create-dev-plan` handoff는 저장이 성공한 뒤 같은 기능을 `$implement-dev-plan`에 위임합니다. 일반 저장이나 marker만을 구현 승인으로 취급하지 마세요.

사용자가 다른 언어를 요청하지 않는 한 질문, 상태 안내와 서술형 산출물에는 현재 대화 언어를 사용하세요. 명령, 식별자, 경로, enum 값과 YAML/JSON 키는 원형을 유지하세요.

운영체제에 맞는 경로 API를 사용하세요. Windows에서도 드라이브 경로와 공백을 보존하고 junction을 포함한 reparse point를 거부하세요. 저장 파일은 BOM 없는 UTF-8과 LF로 작성하세요.

## 인계 확인

이 대화의 최신 `$create-dev-plan` 문서가 최종 검토에 도달했는지 확인하세요. frontmatter와 두 섹션이 완전하고 `@Plan`의 요약과 전체 문서 링크를 사용자에게 제시했어야 합니다. 문서 링크가 없는 이전 확정 계획은 저장 전용 요청과 아래 확인에 이 대화의 검토된 원문 전체를 사용하세요. 초안은 저장하지 마세요. 다음 경로만 허용합니다.

1. 사용자가 최종 검토 시점부터 `$save-dev-plan`을 명시적으로 호출합니다. 구현 marker가 있더라도 저장만 하세요.
2. 아래 handoff의 경우 사용자가 `@Plan` 승인 질문에서 구현을 선택하거나 검토한 계획의 구현을 직접 명확히 요청했습니다. 저장만 해 달라는 요청이 우선합니다.

```yaml
execution_handoff:
  skill: save-dev-plan
  authorization: explicit-user-selection
  automatic_trigger: implement-this-plan
  continuation: implement-dev-plan
```

기존 계획에 같은 필드와 `continuation: save-only`가 있으면 이전 형식의 저장 전용 handoff로 계속 허용하되 구현으로 이어가지 마세요. marker만으로 사용자 선택을 추정하지 마세요. handoff는 새 대화로 이어지지 않습니다.

`continuation: implement-dev-plan` handoff이면 파일을 쓰기 전에 이 SKILL.md 기준 `../implement-dev-plan/SKILL.md`를 읽고 frontmatter `name`이 `implement-dev-plan`인지 확인하세요. sibling이 없거나 유효하지 않으면 다른 경로를 찾거나 설치하지 말고 무변경 중단하세요. 명시적인 `$save-dev-plan` 호출과 이전 `save-only` handoff에는 sibling을 요구하지 마세요.

## 확정 산출물 검증

두 경로 모두 실행 전에 같은 Page와 관련 댓글 또는 같은 Markdown 파일을 다시 읽으세요. 이 대화에서 검토한 원문과 대조하세요. 결정이 다시 열리거나 중요한 내용이 변경됐으면 `@Plan`으로 돌아가 새 검토와 요청을 받으세요. 원문이 없거나 일치 여부가 불확실하면 쓰지 말고 중단하세요. 요약으로 재구성하지 마세요. 댓글, 일반적인 동의와 `done`은 구현을 승인하지 않습니다.

검토한 원문을 사용하고 Page에서는 첫 YAML 블록의 내용만 frontmatter로 해석하세요. 가장 최근의 확정 `$create-dev-plan` 계획에서 다음을 요구하세요.

- 신규 계획의 제목, `base_branch: main`과 위에 일치하는 `execution_handoff` 필드

- 고유한 `feature_id`와 `standard` 또는 `goal-loop`인 `feature_type`
- `docs/dev-plans/specs/<id>/spec.md` 형식의 `spec_path`
- `docs/dev-plans/current-spec.md`인 `current_spec_path`
- `<git-common-dir>/dev-plan-workflow/plans/<id>/plan.md`인 `plan_path`
- 완전한 `Tracked Feature Spec`과 `Local Implementation Plan`
- tracked spec의 `Current Spec Impact`, 사용자 결정 사항과 의미 중심 승인 기준
- local plan의 구현 접근법, 독립적인 `eval_required`·`smoke_required` boolean, 필요성·생략 이유와 적절한 검증 방법
- eval이 필요하면 성공 조건이 있는 실행 가능한 명령
- smoke가 필요하면 안전하고 반복 가능한 명령과 기준 시간(기본 60초), 기준 시간 이내 실행의 근거 또는 합리적인 예상
- goal loop이면 tracked target·guardrail과 local plan의 완전한 `Goal Contract`

신규 계획에는 두 boolean을 모두 요구하세요. 기존 schema-v2 저장물과 그 승인 계획에 두 필드가 모두 없으면 기존 계약대로 둘 다 `true`로 해석하며 소급 완화하지 마세요. 한쪽 필드만 있거나 boolean이 아니거나 계획·state 값이 다르면 무변경 중단하세요. 기존 저장물 재사용 시에도 이 해석과 일치성을 확인하세요.

필요한 계약만 검증하세요. eval이 불필요하면 별도 eval 계약을, smoke가 불필요하면 smoke 계약과 `smoke_threshold_seconds`를 요구하거나 만들어 넣지 마세요. 저장소 필수 검사와 의미 중심 승인 기준은 유지하고 실패·미실행을 성공으로 바꾸지 마세요.

이전 저장 전용 계획을 자동 구현으로 전환하지 마세요. 필요한 내용이 없거나 불완전하면 만들어내지 마세요. `@Plan`과 함께 `$create-dev-plan`으로 돌아가 문서를 보완하고 다시 검토한 후 저장하세요.

## 기능 저장

승인된 `continuation: implement-dev-plan` handoff 또는 같은 검토안의 반복 직접 저장에서는 저장 성공 보고 유무와 관계없이 확정 계획의 제안 ID, 그 ID의 기존 숫자 suffix metadata와 이 확정 계획에 대해 같은 대화에서 이전에 저장했다고 보고한 ID만 조사하세요. 후보를 읽기 전에 절대 Git 공용 metadata부터 후보 directory까지의 모든 경로 구성요소와 후보 artifact가 plain인지 확인하고, commit된 tracked spec을 사용할 때도 등록 worktree 안의 계약 경로와 모든 구성요소가 plain인지 확인하세요. symbolic link나 plain이 아닌 경로는 따라 읽지 말고 unsafe conflict로 무변경 중단하세요. state의 ID와 경로, 임시 또는 commit된 tracked spec, 존재하는 local plan이 확정된 두 섹션을 동일한 ID 정규화로 분리한 내용 및 신규 schema와 일치하는 완성 destination이 정확히 하나이면 기존 ID를 재사용하세요. terminal state나 유효한 `integration.complete` 때문에 local plan 부재가 허용되는 경우에는 일치하는 state·tracked spec과 같은 대화의 확정 계획으로 identity를 확인하세요. 일치하는 destination이 여러 개이거나 이 확정 계획에 대해 이전에 보고한 ID가 불일치하면 suffix나 새 metadata를 만들지 말고 후보와 불일치를 보여 주고 복구 선택을 기다리세요. 일치하는 destination이 없으면 아래의 일반 collision 처리를 계속하세요.

1. 재사용할 저장물이 없으면 확정 ID를 사용합니다. Git metadata, 신규 `spec_path`, branch 또는 등록 worktree와 충돌하면 다음 숫자 suffix를 붙이고 모든 feature-ID-bearing 필드와 경로를 일관되게 갱신합니다. 무관한 서술은 바꾸지 않습니다.
2. `<git-common-dir>/dev-plan-workflow/plans/` 아래 destination과 같은 filesystem의 고유 staging 디렉터리를 만드세요. destination이 이미 있으면 명시적 overwrite 승인 없이 변경하지 마세요.
3. `Tracked Feature Spec`을 다음 frontmatter와 함께 독립된 `spec.md`로 저장하세요. 승인된 문장을 재해석하거나 local 실행 정보를 추가하지 마세요.

   ```yaml
   ---
   feature_id: <id>
   title: <title>
   feature_type: <standard-or-goal-loop>
   current_spec_path: docs/dev-plans/current-spec.md
   ---
   ```

4. `Local Implementation Plan`을 다음 실행 frontmatter와 함께 독립된 `plan.md`로 저장하세요. tracked spec을 복제하지 말고 `spec_path`를 가리키세요.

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

   boolean과 threshold는 확정 계획의 값을 그대로 저장하세요. smoke가 불필요하면 threshold를 생략하세요.

5. 다음 `state.json`을 staging 디렉터리에 작성하고 두 boolean을 확정 계획과 일치시키세요.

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

6. goal loop이면 `goal: null`을 다음 객체로 바꾸고 승인된 objective, budget과 baseline을 채우세요. 선택하지 않은 budget 차원은 `null`로 둡니다.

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

7. staging의 세 파일이 plain file이고 저장 내용과 일치하는지 확인한 뒤 staging 디렉터리를 destination으로 atomic rename하세요. 실패하면 destination을 만들거나 부분 산출물을 남기지 말고 agent 소유 staging만 정리하세요.
8. 저장 단계 자체에서는 main worktree, branch와 index를 변경하거나 구현, 테스트, commit, push하지 마세요.
9. 명시적인 `$save-dev-plan` 호출 또는 이전 `save-only` handoff이면 저장된 ID, 임시 spec·plan 경로와 eventual `spec_path`를 보고하고 다음 수동 명령으로 `$implement-dev-plan <id>`를 보여 주되 직접 실행하지 마세요.
10. 같은 handoff로 이미 구현을 시작했다면 재호출하지 말고 상태를 보고하세요. 승인된 handoff이면 새로 저장했거나 검증된 기존 저장물을 재사용한 뒤에만 확정 ID로 sibling `$implement-dev-plan` 계약을 delegated invocation으로 즉시 적용하세요. 저장 실패, 불일치, 사용자 선택 대기 또는 sibling preflight 실패 후에는 구현 단계에 진입하지 마세요. 저장과 구현 사이에 추가 확인을 요구하지 말고 `$implement-dev-plan`의 모든 안전 중단과 복구 규칙을 보존하세요.

명시적인 사용자 승인 없이 기존 기능 저장물을 덮어쓰지 마세요.
