# 차곡에서 가져올 문서 목록

> 지난 프로젝트(차곡) 문서 저장소의 파일 102개를 어떻게 가져올지 나눈 목록이다. 가져온 것은 표시하고, 나머지는 필요해질 때 가져온다.

## 1. 그대로 가져온 것

- [x] `.editorconfig`, `.gitattributes`, `.gitignore`
- [x] `.github/scripts/secret-scan.sh`, `.github/scripts/workflow-permissions.sh`
- [x] `.github/workflows/labeler.yml`, `.github/workflows/issue-close.yml`, `.github/release.yml`, `.github/ISSUE_TEMPLATE/config.yml`

## 2. 고쳐서 가져온 것

- [x] `CLAUDE.md`, `.claude/rules/ai-rules.md`, `.claude/rules/source-of-truth.md`, `.claude/settings.json` (줄여서 다시 씀)
- [x] `CONTRIBUTING.md`, `CONVENTIONS.md` (장 구성을 따르고 줄여서 다시 씀)
- [x] `.github/workflows/pr-check.yml` (문서 동기화 검사를 변경 메모 검사로 바꿈)
- [x] `.github/PULL_REQUEST_TEMPLATE.md`, 이슈 양식, `CODEOWNERS`, `labeler.yml`, `scripts/setup-labels.sh`
- [x] `docs/README.md`

## 3. 고쳐서 가져올 것 (아직 안 가져옴)

- [ ] 에이전트: `scope-keeper`(범위 판정), `pr-reviewer`(PR 검토), `contract-checker`(API 계약 대조)
- [ ] 스킬: `bug-fix`, `pr-review`, `spec-sync`, `scope-guard`, `release-check`
- [ ] `docs/guide/` 02 협업, 03 개발 절차, 04 AI 사용, 05 FAQ, 06 백업과 복원, 레포 구조 안내
- [ ] `docs/etc/STARTER/` 03 개발환경, 04 Claude 사용, 05 협업 절차, 08 파일 소유와 충돌 방지
- [ ] `docs/quality/`의 품질 점검표와 보안 점검표 (점검 항목만)
- [ ] `CONVENTIONS.md`의 나머지 장: 의존 방향 표, 사람 대신 지키는 장치(아키텍처 테스트), 바꾸거나 더할 때 건드리는 곳

가져올 때 바꿀 것: 차곡 → 미정, 저장소 셋 → 하나(파일 맨 위의 `../chagok-docs/` 경로 설명 삭제), `F-xx` → A·B·C 번호, 차곡의 결정 번호(`D-70`, `D-96` 등)와 승인된 P2 예외 문단 삭제, 정비소 격리 → 방 단위 접근, 사장과 정비사 → 방장과 참여자, M1~M5 → v0.1~v1.0.

## 4. 틀만 가져온 것 (내용은 채우는 중)

- [x] `docs/00`~`13` (00, 01, 02, 04, 06, 07, 08, 10, 12, 13은 1차본. 03, 05, 09, 11은 일부)
- [x] `docs/records/` AI 활용 기록, 트러블슈팅, 후속 개발 항목
- [x] `docs/quality/` 테스트 명세서
- [ ] `docs/etc/STARTER/` 00 개발 현황, 01 담당 배정, 02 이슈 생성 계획, 팀원별 안내 (담당이 정해진 뒤)
- [ ] `docs/quality/` 최종 검증 결과, CI 기준 (그 시점에)

## 5. 가져오지 않는 것

- 저장소 셋을 맞추는 스크립트(`sync-claude.sh`, `setup-workspace.sh`, `update-workspace.sh`, `ai-tools.sh`)와 그 설명(`GUIDE_01`)
- 차곡의 기획안, 조사, 약관 초안
- 시연 데이터용 에이전트와 스킬 (시연 데이터를 따로 만들기로 하면 그때)
- CodeRabbit 리뷰 기록 (CodeRabbit을 쓰지 않으면)
