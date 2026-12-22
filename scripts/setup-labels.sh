#!/usr/bin/env bash
# GitHub 라벨 생성 (저장소마다 한 번). GitHub CLI(gh) 로그인 후:
#   bash scripts/setup-labels.sh <소유자>/<저장소>
set -euo pipefail
REPO="${1:?사용법: bash scripts/setup-labels.sh <소유자>/<저장소>}"
L() { gh label create "$1" --repo "$REPO" --color "$2" --description "$3" --force; }
# 줄기 (기능 이슈에 하나는 반드시)
L "메인1"     B60205 "영상과 사진으로 장소 찾기 (A1~A5)"
L "메인2"     D93F0B "가벼운 지도 계획 (B1~B6)"
L "바탕"      5319E7 "가입, 방, 초대 (C1~C3)와 프로젝트 생성, 공통 코드"
L "다음단계"  C2E0C6 "이번 범위 밖. 메인 기능이 끝난 뒤에 결정한다"
# 이슈 유형
L "bug"       D73A4A "명세와 다른 동작"
L "결정필요"  000000 "팀 결정이 있어야 진행 가능"
L "docs"      0075CA "문서"
# PR 영역과 유형 (labeler 자동)
L "server"    1D76DB "서버 코드 변경"
L "web"       0E8A16 "화면 코드 변경"
L "db"        7057FF "마이그레이션 변경"
L "ci"        BFDADC "GitHub 설정, 자동 검사, AI 설정"
L "feature"   A2EEEF "기능 PR"
L "fix"       F9D0C4 "버그 수정 PR"
L "release"   000000 "develop → main 릴리스 PR"
# 완료 확인
L "done-verified" 2DA44E "완료 조건 확인됨. develop에 합쳐지면 issue-close가 이슈를 닫는다"
