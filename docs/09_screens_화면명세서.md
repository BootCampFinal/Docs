# 09 화면 명세서

> 화면 목록과 프로토타입에서 가져다 쓸 파일. 화면 번호 S의 원본이다.

상태: 일부 (2026-12-22). 화면별 상세는 채우지 않았다.

## 1. 화면 목록

프로토타입 파일의 위치는 `web/src/components/` 아래다.

| 번호 | 화면 | 기능 | 프로토타입에서 가져다 쓸 것 | 고칠 것 |
|---|---|---|---|---|
| S-01 | 가입과 로그인 | C1 | `account/` | 서버 연결 |
| S-02 | 내 방 목록과 방 만들기 | C2 | `trip/NewTripForm.tsx`, `plan-trip/PlanHome.tsx` | 지역(국내, 일본) 선택 추가. 축제 중심의 홈은 쓰지 않는다 |
| S-03 | 방 화면 (지도와 옆 패널) | A1~A5, B1~B6 | `plan-trip/TripMapScreen.tsx`, `plan-trip/RouteEditor.tsx`(끌기 코드), `plan-trip/PickPlaces.tsx`, `plan-trip/ReelsPlan.tsx`, `save/SaveView.tsx`, `plan-trip/parts.tsx`의 `KindChip` | 그림 지도(`LocalMap`)를 실제 지도로 교체. 요금제와 사용 한도 코드(`plan/plan-state.ts`) 제거 |
| S-04 | 초대 링크로 참여 | C3 | `plan-trip/Invite.tsx` | 예시 일행(민지, 서준)을 실제 참여자로 교체 |

## 2. 공통

- 주 색은 `#0A72B5`이고 색과 글자 크기는 `web/src/app/globals.css`에 있다.
- 화면 문구는 한국어로, 쉬운 말로 쓴다.
- 디자인이 없는 새 화면은 피그마에 먼저 그리고 나서 코딩한다.
- 프로토타입은 자료를 브라우저에만 저장한다. 서버 호출로 바꾸는 일은 그 화면을 맡은 기능의 브랜치에서 한다.

## 3. 화면별 상세

(비어 있음)
