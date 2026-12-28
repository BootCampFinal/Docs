# 미정(美定) Docs

함께 여행 갈 사람들이 같은 일정을 동시에 고치는 여행플래너의 기획, 규칙, 결정 기록.

**지금 단계:** [M1 함께 짜는 여행 일정](milestones/M1.md)

## 레포 3개

| 레포 | 내용 |
|---|---|
| Docs (여기) | 무엇을 왜 만드는지, 기능 규칙, 결정 기록, 공통 작업 규칙 |
| Backend | 서버 코드, DB 마이그레이션, API |
| Frontend | 화면 코드 |

세 레포를 한 폴더 아래에 아래 이름으로 나란히 받는다. 코드 레포의 `CLAUDE.md`와 스킬이 `../docs`를 읽기 때문이다.

```text
travel-planner/
├─ docs/
├─ backend/
└─ frontend/
```

Docs는 앱 실행에 필요하지 않다. 내용을 코드 레포로 복사하지 않고 이곳에서 읽는다.

## 문서

| 알고 싶은 것 | 볼 곳 | 고치는 방법 |
|---|---|---|
| 무엇을 왜 만드나 | [product.md](product.md) | 덮어써서 최신으로 유지 |
| 전체 구조 | [architecture.md](architecture.md) | 덮어써서 최신으로 유지 |
| 기능의 현재 규칙 | `features/` | 덮어써서 최신으로 유지 |
| 이번에 만들 범위 | `milestones/` | 마일스톤마다 새 파일, 끝나면 고치지 않음 |
| 왜 이렇게 정했나 | `decisions/` | 결정마다 새 파일, 확정 후 고치지 않음 |
| 코드를 어디에 두나 | [conventions.md](conventions.md) | 덮어써서 최신으로 유지. 코드 레포의 구조 검사와 함께 수정 |
| AI 공통 작업 규칙 | [CLAUDE.md](CLAUDE.md) | 덮어써서 최신으로 유지 |
| AI가 이슈를 만드는 순서 | [ai/issue-writer.md](ai/issue-writer.md) | 덮어써서 최신으로 유지. Docs의 스킬이 읽음 |
| AI가 이슈를 구현하는 순서 | [ai/issue-coder.md](ai/issue-coder.md) | 덮어써서 최신으로 유지. 코드 레포의 스킬이 읽음 |
| AI가 버그를 고치는 순서 | [ai/bug-fix.md](ai/bug-fix.md) | 덮어써서 최신으로 유지. 코드 레포의 스킬이 읽음 |
| AI가 PR을 리뷰하는 순서 | [ai/pr-review.md](ai/pr-review.md) | 덮어써서 최신으로 유지. 세 레포의 스킬이 읽음 |
| API 요청과 응답 | Backend 코드에서 생성 | 손으로 쓰지 않음 |
| DB 테이블 | Backend의 마이그레이션 파일 | 손으로 쓰지 않음 |
| 실행 방법 | Backend, Frontend의 `README.md` | 코드와 같은 PR에서 수정 |

같은 내용은 한 곳에만 적고, 다른 문서에서는 링크한다. 코드가 생기기 전에는 [07 데이터](specs/07_data_ERD.md)와 [08 API](specs/08_api_API명세.md) 명세를 설계 초안으로 쓴다. 기능 규칙은 [04 기능 명세](specs/04_features_기능명세.md)에서 시작하고, 만든 기능부터 `features/`로 옮긴다. 명세에 나오는 `00`과 `13`은 원래 기획 문서의 번호이고 이 레포에는 없다. 범위는 00 대신 [M1](milestones/M1.md)을, 바꾼 이유는 13 대신 `decisions/`를 본다.

## 마일스톤 진행 순서

1. [양식](milestones/_template.md)을 복사해 `M번호.md`를 만들고 범위와 완료 조건을 적는다.
2. 관련 기능 문서를 고친다. 새 기능이면 [양식](features/_template.md)을 복사한다.
3. 되돌리기 어려운 선택이 있으면 [결정 기록](decisions/_template.md)을 남긴다.
4. 기능 하나를 화면부터 DB까지 한 이슈로 Docs에 만든다.
5. 완료 조건을 실제 화면에서 확인한다.
6. 마일스톤 파일에 결과를 적고, 이 파일의 「지금 단계」를 바꾼다.

## AI로 이슈 만들기

`docs` 폴더에서 Claude Code를 열고 `/mijeong-issue-writer M1 1단계`처럼 범위나 기능 번호, 버그 증상을 적는다. 초안을 확인하고 「올려」라고 답하면 이 레포에 이슈를 만든다. 올리려면 GitHub CLI(`gh`) 로그인이 필요하다.

## AI로 이슈 구현하기

1. `docs` 폴더를 최신으로 받는다. `#번호`로 쓰려면 GitHub CLI(`gh`)를 설치하고 로그인해 둔다.
2. `backend` 또는 `frontend` 폴더에서 Claude Code를 연다. 위 폴더에서 열면 레포 설정이 적용되지 않을 수 있다.
3. `/mijeong-issue-coder #번호`라고 적는다.
4. 계획을 확인하고 「진행」이라고 답한다.

서버와 화면이 모두 있는 이슈는 두 레포에서 각각 실행한다.

## AI로 버그 고치기

고칠 레포 폴더에서 `/mijeong-bug-fix #번호`라고 적거나 증상을 적는다. 원인과 고칠 곳을 확인하고 「진행」이라고 답한다.

## AI로 PR 리뷰하기

PR이 있는 레포 폴더에서 `/mijeong-pr-review #PR번호`라고 적는다. PR을 올리기 전이면 번호 없이 적는다. 결과를 보여 준 뒤 무엇이 더 필요한지 물으면, 생각한 것을 답해야 리뷰가 끝난다.

## PR 자동 검사 (CI)

| 이름 | 하는 일 |
|---|---|
| `pr-check` | 세 레포 공통. 브랜치 이름, Docs 이슈 링크, 비밀값, DB 마이그레이션 규칙 |
| `test` | Backend는 구조 검사와 빈 MySQL에서 빌드·테스트, Frontend는 구조 검사와 코드 검사·테스트·빌드, Docs는 링크 검사 |

- 하나라도 실패하면 머지하지 않는다. 브랜치 보호에서 두 검사를 필수로 고르고, `develop`에는 머지 전에 최신으로 맞추는 설정도 켠다.
- 앱 코드가 없을 때만 테스트를 건너뛴다.
- `pr-check.yml`과 `pr_check.py`는 이 레포가 원본이다. 고치면 다른 두 레포에도 같은 파일을 넣는다.

## 작업 흐름

1. Docs에서 「기능」 양식으로 이슈를 하나 만든다. 이미 만든 기능이 잘못 움직이면 「버그」 양식을 쓴다.
2. 규칙이 새로 생기거나 바뀌면 Docs PR을 먼저 올린다. 바뀌지 않으면 만들지 않는다.
3. Backend, Frontend PR에 그 이슈를 링크한다. Docs PR이 있으면 함께 링크한다.
4. 머지 순서는 Docs → Backend → Frontend다. 기존 API를 없애거나 모양을 바꿀 때는 화면이 깨지지 않게 순서를 따로 정한다.
5. `develop`을 받아 화면에서 완료 조건을 확인한 뒤 이슈를 직접 닫는다. PR 하나가 머지될 때 자동으로 닫히지 않게 한다.
6. 세 레포의 `develop`을 함께 실행해 이상이 없으면 `develop` → `main` PR을 올린다. 본문에 확인한 것을 적는다. 머지 순서는 4번과 같고, 「Create a merge commit」으로 합친다. Squash로 합치면 다음에 같은 변경이 충돌할 수 있다.

- 브랜치 이름: `feature/이슈번호-짧은-이름`, `fix/이슈번호-짧은-이름`. 문서는 `docs/`, 설정은 `chore/`로 시작한다. 이슈번호는 Docs 이슈의 번호다.
- 작업 브랜치는 최신 `develop`에서 만들고, PR도 `develop`으로 올린다. 세 레포의 기본 브랜치가 `develop`이다.
- 머지하기 전에 최신 `develop`을 내 브랜치에 합치고 다시 검증한다. 머지한 작업 브랜치는 지운다. `develop`과 `main`은 지우지 않는다.
- `main`에는 `develop`만 PR로 합친다. 다른 브랜치에서 올리면 `pr-check`가 실패한다.
- `develop`과 `main`에는 바로 push하지 않는다. 세 레포 모두 GitHub에서 두 브랜치의 보호를 켠다.
- PR은 작성자가 아닌 한 명이 확인한다.
