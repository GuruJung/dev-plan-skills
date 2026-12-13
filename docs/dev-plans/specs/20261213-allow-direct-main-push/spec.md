---
feature_id: 20261213-allow-direct-main-push
title: main 직접 push 허용 및 전역 스킬 배포
feature_type: standard
current_spec_path: docs/dev-plans/current-spec.md
---

# Tracked Feature Spec

## 1. 개요

이 저장소의 `main` 변경에 적용되는 PR 필수 요구사항을 제거한다.

사용자의 명시적인 요청에 따라 검증된 변경사항을 `main`에 직접 push할 수 있도록 한다. 기존 검증 기준과 Git 이력 보호 정책은 유지한다.

## 2. 요구사항

### GitHub 저장소 운영 정책

- `main`에 직접 push하는 것을 허용한다.
- PR 생성과 병합을 필수 절차에서 제외한다.
- PR을 선택적으로 사용하는 경우 기존 대화 해결 및 승인 정책을 유지한다.
- `Validation`과 `Secret scan` 검사를 유지한다.
- 선형 Git 이력을 유지한다.
- 강제 push 및 브랜치 삭제 금지를 유지한다.
- 공개 커밋의 개인정보 보호 정책을 유지한다.

### 개발 계획 워크플로

기존 dev-plan 스킬의 다음 정책을 유지한다.

- 기능별 branch와 worktree 사용
- 기능 명세와 로컬 구현 계획 분리
- 필요한 검증 수행
- 독립 리뷰 수행
- 검증된 feature tree의 단일 squash commit 통합
- 사용자 승인 없는 자동 push 금지

직접 push 허용은 사용자가 명시적으로 요청한 원격 반영에 적용한다.

## 3. 제외 범위

- GitHub Ruleset 및 브랜치 보호 설정 변경
- GitHub Actions 검사 삭제 또는 완화
- 기존 dev-plan 스킬의 자동 push 정책 변경
- 다른 저장소의 Git 운영 정책 변경
- 기존 기능 명세의 역사적 결정 내용 수정
- 기존 feature branch 및 worktree 삭제

## 4. Current Spec Impact

`replace`

`docs/dev-plans/current-spec.md`의 `GitHub 저장소 운영` 절에서 PR을 필수로 요구하는 기존 규정을 다음 내용으로 교체한다.

> - `main`에 직접 push할 수 있다. 모든 변경은 최신 `main`을 기준으로 `Validation`과 `Secret scan` 검사를 통과해야 하며 선형 이력을 유지한다. 관리자에게도 같은 보호를 적용하고 강제 push와 브랜치 삭제를 금지한다.
> - PR을 사용하는 경우에는 병합 전에 대화를 해결한다. 필수 승인 리뷰 수는 0이다.
> - 이 GitHub 정책은 스킬의 로컬 통합 동작과 자동 push 금지 경계를 변경하지 않는다.

기존 공개 저장소의 개인정보 보호 정책과 나머지 현재 의도를 모두 보존한다.

전체 서술 언어를 한국어로 유지하고 이번 기능 명세를 관련 결정 근거로 연결한다.

## 5. 사용자 결정

| 결정 사항 | 사용자 선택 | 이유 및 적용 범위 |
|---|---|---|
| PR 필수 요구 | 삭제 | 직접 `git push`를 사용할 수 있도록 요청함 |
| 원격 반영 방법 | `main` 직접 push | 이번 변경과 기존 미반영 변경을 함께 반영 |
| 개발 절차 | 기존 dev-plan 스킬 사용 | 이번 정책 변경에도 표준 개발 절차 적용 |
| 추가 배포 대상 | a05 | 저장소 동기화 후 최신 dev-plan 스킬 설치 |

## 6. 승인 기준

- [ ] 현재 명세에서 PR 필수 요구사항이 제거된다.
- [ ] `main` 직접 push가 명시적으로 허용된다.
- [ ] 사용자 승인 없는 자동 push 금지 정책이 유지된다.
- [ ] 기존 검증 및 이력 보호 정책이 유지된다.
- [ ] 기존 기능 명세와 개발 계획 스킬의 동작이 불필요하게 변경되지 않는다.
- [ ] 현재 명세의 다른 개발 의도가 보존된다.
