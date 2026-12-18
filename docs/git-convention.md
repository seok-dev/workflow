# WorkFlow Git Convention

WorkFlow 프로젝트의 일관된 형상 관리와 작업 이력 추적을 위한 Git 사용 규칙을 정의한다.

## 1. Branch Strategy

Git Flow를 간소화한 브랜치 전략을 사용한다.

### 브랜치 구성

| Branch | 역할 | 생성 기준 | 병합 대상 |
|---|---|---|---|
| main | 배포 가능한 안정적인 버전 | - | - |
| develop | 개발 기능 통합 | main | main |
| feature | 신규 기능 개발 | develop | develop |
| fix | 버그 수정 | develop | develop |
| refactor | 코드 구조 개선 | develop | develop |
| docs | 문서 작성 및 수정 | develop | develop |
| test | 테스트 코드 작성 | develop | develop |
| chore | 환경 설정 및 기타 작업 | develop | develop |
| perf | 성능 개선 | develop | develop |
| ci | CI/CD 설정 | develop | develop |

### 브랜치 구조 예시

```text
main
 └── develop
      ├── feature/3-employee-create
      ├── fix/5-login-error
      ├── refactor/7-employee-service
      ├── docs/1-git-convention
      └── chore/9-project-initialization
```

## 2. Branch Naming Convention

### 기본 형식

```text
{type}/{issue-number}-{description}
```

### 작성 규칙

- 영문 소문자를 사용한다.
- 단어는 하이픈(-)으로 구분한다.
- 관련 GitHub Issue 번호를 포함한다.
- 작업 내용을 간결하게 표현한다.
- 하나의 Issue당 하나의 작업 브랜치 생성을 원칙으로 한다.

### 예시

```text
feature/3-employee-create
fix/5-login-error
docs/1-git-convention
refactor/7-employee-service
chore/9-project-initialization
```

## 3. Commit Convention

Conventional Commits 형식을 참고하여 작성한다.

### 기본 형식

```text
type: 작업 내용 (#issue-number)
```

### Commit Type

| Type | 설명 |
|---|---|
| feat | 새로운 기능 추가 |
| fix | 버그 수정 |
| docs | 문서 작성 및 수정 |
| style | 코드 포맷 변경 |
| refactor | 기능 변경 없는 코드 구조 개선 |
| test | 테스트 코드 추가 및 수정 |
| chore | 환경 설정 및 기타 작업 |
| perf | 성능 개선 |
| ci | CI/CD 관련 설정 |
| revert | 기존 커밋 되돌리기 |

### 작성 규칙

- 커밋 타입은 영문 소문자를 사용한다.
- 제목은 한글로 간결하게 작성한다.
- 제목 마지막에 마침표를 작성하지 않는다.
- 관련 Issue 번호를 포함한다.
- 하나의 커밋에는 하나의 논리적인 변경 사항을 담는다.

### 예시

```text
feat: 사원 등록 기능 구현 (#3)
fix: 로그인 실패 시 예외 처리 수정 (#5)
docs: Git 브랜치 전략 및 커밋 컨벤션 문서 작성 (#1)
refactor: 사원 조회 로직 분리 (#7)
test: 사원 등록 단위 테스트 추가 (#10)
```

## 4. Pull Request Convention

### PR 제목 형식

```text
[Type] 작업 내용
```

### 예시

```text
[Feature] 사원 등록 기능 구현
[Fix] 로그인 실패 시 예외 처리 수정
[Docs] Git 브랜치 전략 및 커밋 컨벤션 문서 작성
[Refactor] 사원 조회 로직 분리
```

### 작성 규칙

- PR 템플릿을 활용하여 작성한다.
- 관련 Issue 번호를 명시한다.
- 주요 변경 사항과 구현 방법을 작성한다.
- 테스트 방법 및 결과를 작성한다.
- 화면 변경이 있는 경우 스크린샷을 첨부한다.
- 코드 리뷰 및 피드백 반영 후 병합한다.

### Issue 연결

```text
Related to #1
```

## 5. Merge Strategy

| 병합 방향 | 병합 방식 |
|---|---|
| 작업 브랜치 → develop | Squash and Merge |
| develop → main | Create a Merge Commit |

- 작업 브랜치는 병합 완료 후 삭제한다.
- Squash 커밋 메시지는 커밋 컨벤션을 따른다.
- main과 develop 브랜치에 직접 커밋하지 않는다.
- develop 병합 완료 후 관련 Issue를 종료한다.

## 6. Development Workflow

1. GitHub Issue를 생성한다.
2. develop 브랜치로 전환한다.
3. 원격 저장소의 최신 변경 사항을 가져온다.
4. Issue 번호를 기반으로 작업 브랜치를 생성한다.
5. 작업을 진행하고 변경 사항을 커밋한다.
6. 원격 저장소에 작업 브랜치를 Push한다.
7. develop 브랜치를 대상으로 PR을 생성한다.
8. 코드 리뷰 및 피드백을 반영한다.
9. PR을 병합한다.
10. 관련 Issue를 종료한다.
11. 작업 브랜치를 삭제한다.

### 작업 예시

```bash
# develop 브랜치 전환 및 최신화
git switch develop
git pull --ff-only origin develop

# 작업 브랜치 생성
git switch -c feature/3-employee-create

# 변경 사항 확인
git status

# 변경 사항 스테이징
git add src/

# 커밋
git commit -m "feat: 사원 등록 기능 구현 (#3)"

# 원격 저장소에 Push
git push -u origin feature/3-employee-create
```