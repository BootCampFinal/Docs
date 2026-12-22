# 미정

> 「미정」은 프로젝트 이름이다(떠나요에서 바뀌었다).

영상과 사진에서 본 장소를 찾아 지도에 모으고, 일행과 함께 끌어다 놓으며 여행 일정을 짜는 웹 서비스다. 팀은 4명이고 발표는 2027년 1월 14일이다.

## 이 저장소

문서, 협업 규칙, Claude 설정, 화면 코드, 서버 코드를 한 저장소에 둔다.

| 위치 | 내용 |
|---|---|
| [`docs/`](docs/README.md) | 기획·설계 문서 00~13, 변경 메모, 기록. 문서 지도에서 시작한다 |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | 브랜치, 이슈, 커밋, PR, 릴리스, 문서 반영 규칙 |
| [`CONVENTIONS.md`](CONVENTIONS.md) | 서버와 화면의 코드 구조 규칙 |
| [`CLAUDE.md`](CLAUDE.md), `.claude/` | Claude로 작업할 때의 규칙, 에이전트 세 개, 권한 설정 |
| `.github/` | 이슈와 PR 양식, 자동 검사 |
| `web/` | 화면 (Next.js). 프로토타입 코드를 여기로 옮긴다 |
| `server/` | 서버 (Spring Boot). 새로 만든다 |

## 처음 할 일

1. [`CONTRIBUTING.md`](CONTRIBUTING.md) 부록의 초기 설정 체크리스트를 따라 저장소를 설정한다.
2. [`docs/12_backlog_작업분배.md`](docs/12_backlog_작업분배.md) 2장의 준비 작업부터 이슈로 만든다.
3. 문서 1차본(00, 04, 07, 08)의 💡와 ❓를 팀이 확인한다.

## Claude로 작업하기

Claude Code를 이 저장소에서 열면 `CLAUDE.md`와 `.claude/rules/`가 적용된다. `/agents`로 에이전트 세 개가 보이는지 확인한다.

- "issue-planner로 C1 이슈 초안 만들어 줘" → 초안을 읽고 → "승인. 올려 줘"
- "issue-coder로 #3 구현 계획 세워 줘" → 계획을 읽고 → "승인. 구현해 줘"
- 주차 태그를 찍기 전: "docs-keeper로 변경 메모 반영하고 주차 점검해 줘"
