# 10 연결표

> 기능 → API → 테이블 → 화면. 번호의 원본은 04, 08, 07, 09다. 이 표가 그 문서들과 다르면 그 문서들이 맞다.

상태: 1차본 (2026-12-22, 팀 확인 전)

| 기능 | API | 테이블 | 화면 |
|---|---|---|---|
| A1 유튜브 링크로 찾기 | API-20, API-21, API-22 | `media_job`, `media_analysis`, `candidate` | S-03 |
| A2 사진으로 찾기 | API-20, API-21 | `media_job`, `media_analysis`, `candidate` | S-03 |
| A3 릴스 파일로 찾기 | API-20, API-21 | `media_job`, `media_analysis`, `candidate` | S-03 |
| A4 후보 담기 | API-11, API-23 | `candidate`, `place` | S-03 |
| A5 관련 장소 보여 주기 | API-24 | `place` (읽기만) | S-03 |
| B1 지도 중심 화면 | API-06, API-12 | `room`, `room_member`, `place` | S-03 |
| B2 검색해서 모아 두기 | API-10, API-11 | `place` | S-03 |
| B3 분류 | API-13 | `place` | S-03 |
| B4 끌어서 날짜에 넣기 | API-14 | `place`, `room` | S-03 |
| B5 지도 핀을 끌어 날짜에 넣기 | API-14 | `place`, `room` | S-03 |
| B6 함께 고치기 | API-12, API-15 | `place`, `room` | S-03 |
| C1 회원가입과 로그인 | API-01, API-02, API-03, API-05 | `app_user` | S-01 |
| C2 여행 방 만들기 | API-04, API-05, API-06 | `room`, `room_member` | S-02 |
| C3 초대 링크로 참여 | API-07, API-08 | `room`, `room_member` | S-04 |
