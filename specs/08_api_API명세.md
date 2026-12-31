# 08 API 명세

> 이 문서는 무엇의 원본인가: **API 번호, 요청·응답, 에러 코드, 값 목록(enum), 권한·격리 테스트(X-xx), JSON 예시**
> 누가 쓰나: 도메인관리 + 백엔드 구현 담당 (프론트 구현 담당 검토)
> 언제 확정하나: M1 설계 확정(`v0.1-m1-design`). 이후 바꾸려면 `결정` 이슈 → 변경 메모 → 이 문서(표 + JSON 예시) + 13 한 줄

상태: 초안 (2026-12-27 유튜브·사진 장소 찾기 M1 제외와 문서 검토 결과, 2026-12-28 결정 반영)

> 원본(12월 27일 초안)의 사본이다. 장소 검색(우리 DB), 변경 기록, WebSocket 신호 결정을 반영했다. M1 범위는 [M1](../milestones/M1.md)을 따른다.

💡 = 제안값, ❓ = 결정 필요(문서 끝 목록). 「M1 제외」인 API, 에러 코드, 값은 마일스톤 1에서 만들지 않는다. API의 모양은 팀 확정 사항을 지키려고 제안한 것이다 💡.

> **표와 JSON 예시는 글자까지 같아야 한다.** 필드 이름·타입·null 여부·값이 다르면 프론트 타입과 백엔드 DTO가 서로 다른 쪽을 따라간다. 장소 ID와 좌표는 모양을 보여 주는 예시 값이다.

---

## 0. 공통

### 0.1 기본

| 항목 | 규칙 |
|---|---|
| 주소 | `/api/**`. API-04만 예외 |
| 형식 | JSON, UTF-8. 필드 이름 camelCase (07의 `day_number` → `dayNumber`) |
| 인증 | 세션 쿠키 (`HttpOnly`, `SameSite=Lax`). 내용을 바꾸는 요청은 가입과 로그인까지 모두 `XSRF-TOKEN` 쿠키의 값을 `X-XSRF-TOKEN` 헤더로 보냄. 이 쿠키는 API-05를 부르면 로그인하지 않았어도 받고, 로그인하거나 로그아웃하면 값이 바뀜 |
| 날짜·시각 | 날짜 `"2027-02-06"`, 시작 시각 `"09:30"` (한국 시간). 나머지 일시는 UTC `"2026-12-24T06:00:00Z"` |
| 이용자 | 요청에 이용자 id를 받지 않는다. 세션의 이용자만 쓴다 (07 I-04) |
| 고치기(PATCH) | 보낸 칸만 바꾼다. 보내지 않은 칸은 그대로, `null`은 비우기 |
| 버전 | 회의실을 바꾸는 API는 새 `version`을 돌려준다. 예외: API-06, API-16, API-21은 `version`을 올리지만 돌려주지 않는다. API-13은 API-11에 보이는 것을 바꾸지 않으므로 올리지 않는다. API-10은 회의실이 없어진다. **화면은 이 값으로 자기 번호를 올리지 않고** API-11의 응답으로만 올린다. 그사이 다른 사람이 바꾼 것을 놓치지 않기 위해서다 |
| 공통 오류 | 로그인이 필요한 API는 401 `AUTH_REQUIRED`, 회의실 API는 404 `NOT_FOUND`와 403 `FORBIDDEN`, 모든 API는 500 `INTERNAL_ERROR`가 날 수 있다. 각 API의 "에러" 줄에는 그 밖의 것만 적는다 |

**확인 순서** (회의실 API 공통): 로그인(401) → 일행인지(404) → 권한(403) → 입력(400) → 주소와 본문의 대상이 이 회의실에 있는지(404. `beforeItemId`만 예외로 맨 끝에 놓는다) → 업무 규칙(409, 410). 내용을 바꾸는 요청은 하나가 트랜잭션 하나이고, 시작할 때 그 회의실 줄을 잠근다. API-16은 코드로 회의실을 찾은 뒤 잠그고, 잠근 다음 인원과 링크를 다시 확인한다. 격리 수준은 `READ COMMITTED`다 (07 1장).

### 0.2 공통 응답

성공:

```json
{
  "success": true,
  "data": {},
  "error": null
}
```

돌려줄 것이 없으면 `data`가 `null`이다. 응답의 칸은 빠지지 않는다. 값이 없으면 `null`을 넣고, API 문서에는 `null`이 될 수 있는 칸을 따로 표시한다. 실패:

```json
{
  "success": false,
  "data": null,
  "error": {
    "code": "INVALID_INPUT",
    "message": "입력값을 확인해 주세요.",
    "fieldErrors": [
      { "field": "endDate", "reason": "여행 기간은 30일까지입니다." }
    ],
    "details": null
  }
}
```

`fieldErrors`는 `INVALID_INPUT`일 때만 채우고 그 밖에는 빈 배열이다. 화면은 `message`가 아니라 `code`를 보고 동작을 정한다.

### 0.3 에러 코드 (백엔드 `ErrorCode`와 1:1)

| 코드 | HTTP | 언제 | 단계 |
|---|---|---|---|
| `AUTH_REQUIRED` | 401 | 로그인하지 않았거나 세션이 끝남 | P0-핵심 |
| `LOGIN_FAILED` | 401 | 이메일이 없거나 비밀번호가 틀림 (같은 응답) | P0-핵심 |
| `FORBIDDEN` | 403 | 일행이지만 권한이 부족함. CSRF 토큰이 맞지 않음 | P0-핵심 |
| `NOT_FOUND` | 404 | 없거나, 지워졌거나, 내가 볼 수 없는 것. 일행이 아닌 회의실도 포함 | P0-핵심 |
| `INVALID_INPUT` | 400 | 검증 실패, 잘못된 JSON, 형식 불일치 | P0-핵심 |
| `INVITE_EXPIRED` | 410 | 7일이 지났거나 새 링크로 바뀐 초대 링크 | P0-핵심 |
| `ROOM_FULL` | 409 | 8명이 참 | P0-핵심 |
| `CONFLICT` | 409 | 지금 상태에서는 할 수 없음. 이유는 `message`로 알림 (이미 있는 이메일·태그·후보지, 기본 폴더 삭제 등) | P0-핵심 |
| `LIMIT_EXCEEDED` | 429 | 하루 한도를 넘음 (API-37에서만 씀) | M1 제외 |
| `EXTERNAL_API_FAILED` | 502 | 외부 API가 응답하지 않음 (API-37에서만 씀) | M1 제외 |
| `INTERNAL_ERROR` | 500 | 그 밖. 내부 정보 노출 없음 | P0-핵심 |

### 0.4 값 목록 (enum)

| 이름 | 값 |
|---|---|
| 역할 `role` | `OWNER` 방장 · `EDITOR` 편집자 · `VIEWER` 뷰어 |
| 일행 상태 `status` | `ACTIVE` 참여 중 · `LEFT` 스스로 나감 · `REMOVED` 내보냄 |
| 타고 가는 것 `transport` | `PLANE` 비행기 · `TRAIN` 기차 · `BUS` 버스 · `CAR` 자동차 · `SHIP` 배 💡 |
| 요청 상태 (DB) | `PENDING` 기다림 · `APPROVED` 허용 · `REJECTED` 거절 · `CANCELED` 취소 (요청한 사람이 나가거나 내보내짐) |
| 핀 모양 `code` | `SIGHT` 명소 · `FOOD` 음식점 · `CAFE` 카페 · `SHOP` 쇼핑 · `ETC` 기타 · `CUSTOM` 직접 만든 태그 |
| 후보지·숙소 출처 `source`, `type` | `PUBLIC` 공공 자료 · `PIN` 직접 찍음 |
| 변경 종류 `action` | `CREATE` 만듦 · `UPDATE` 고침 · `MOVE` 순서·날짜 바꿈 · `DELETE` 지움 · `UNDO` 되돌림 |
| 변경 대상 `targetType` | `ROOM` 회의실 · `FOLDER` 폴더 · `TAG` 태그 · `PLACE` 후보지 · `PLAN_ITEM` 일정 항목 · `STAY` 숙소 |
| 경로 종류 `type` | `ROAD` 자동차 경로 · `STRAIGHT` 직선 |
| 영상 상태 `status` (M1 제외) | `WAITING` 기다림 · `RUNNING` 분석 중 · `DONE` 끝남 · `FAILED` 실패 |
| 나라 `country` | `KR` 한국 (일본을 더할 때 `JP`) |

### 0.5 P0-나머지에서 API-11에 더하는 것

```json
{
  "stays": [
    { "id": 51, "name": "광안리 숙소", "address": null, "latitude": 35.1532, "longitude": 129.1186, "checkIn": "2027-02-06", "checkOut": "2027-02-08", "source": "PIN", "publicPlaceId": null }
  ]
}
```

### 0.6 끊겼다가 다시 연결될 때 (P0-나머지, F-SYNC-03)

- 만들기(POST)에는 화면이 만든 무작위 번호를 `X-Request-Id` 헤더로 보낸다. 같은 번호가 다시 오면 새로 만들지 않고 전에 만든 번호를 돌려준다 (T-47).
- 고치기(PATCH·PUT)에는 고친 뒤 지난 시간 `ageMs`를 보낸다. 서버는 받은 시각에서 이만큼 빼서 고친 시각을 구한다. 기기의 시계가 틀려도 상관없다.
- 같은 칸을 더 나중에 고친 기록이 있으면 그 칸은 건너뛰고 `skippedFields`에 이름을 적는다 (T-46).

## 1. API 목록

권한의 원본이다. 「방장·편집자」라고 적은 것은 뷰어가 부르면 403이다.

| API | 메서드 | 경로 | 기능 | 단계 | 권한 |
|---|---|---|---|---|---|
| API-01 | POST | `/api/auth/signup` | F-AUTH-01 | P0-핵심 | 누구나 |
| API-02 | POST | `/api/auth/login` | F-AUTH-01 | P0-핵심 | 누구나 |
| API-03 | POST | `/api/auth/logout` | F-AUTH-03 | P0-핵심 | 로그인 |
| API-04 | GET | `/oauth2/authorization/{provider}` | F-AUTH-02 | P0-핵심 | 누구나 |
| API-05 | GET | `/api/me` | F-AUTH-03 | P0-핵심 | 로그인 |
| API-06 | PATCH | `/api/me` | F-AUTH-03 | P0-핵심 | 로그인 |
| API-07 | GET | `/api/rooms` | F-ROOM-02 | P0-핵심 | 로그인 |
| API-08 | POST | `/api/rooms` | F-ROOM-01 | P0-핵심 | 로그인 |
| API-09 | PATCH | `/api/rooms/{roomId}` | F-ROOM-03, F-SYNC-02, F-SYNC-03 | P0-핵심 | 방장·편집자 |
| API-10 | POST | `/api/rooms/{roomId}/delete` | F-ROOM-04 | P0-핵심 | 방장 |
| API-11 | GET | `/api/rooms/{roomId}/state?since=` | F-SYNC-01, F-MEMBER-01, F-PLACE-03, F-PLAN-05, F-MAP-01, F-MAP-02, F-MAP-03, F-MAP-04, F-STAY-03 | P0-핵심 | 일행 모두 |
| API-12 | GET | `/api/rooms/{roomId}/invite` | F-INVITE-01 | P0-핵심 | 일행 모두 |
| API-13 | POST | `/api/rooms/{roomId}/invite` | F-INVITE-02 | P0-핵심 | 방장 |
| API-14 | PATCH | `/api/rooms/{roomId}/link-role` | F-INVITE-03 | P0-핵심 | 방장 |
| API-15 | GET | `/api/invites/{code}` | F-INVITE-04 | P0-핵심 | 누구나 |
| API-16 | POST | `/api/invites/{code}/join` | F-INVITE-04 | P0-핵심 | 로그인 |
| API-17 | POST | `/api/rooms/{roomId}/edit-requests` | F-MEMBER-02 | P0-핵심 | 뷰어 |
| API-18 | PATCH | `/api/rooms/{roomId}/edit-requests/{requestId}` | F-MEMBER-02 | P0-핵심 | 방장 |
| API-19 | PATCH | `/api/rooms/{roomId}/members/{memberId}` | F-MEMBER-02 | P0-핵심 | 방장 |
| API-20 | DELETE | `/api/rooms/{roomId}/members/{memberId}` | F-MEMBER-03, F-INVITE-02 | P0-핵심 | 방장 |
| API-21 | DELETE | `/api/rooms/{roomId}/members/me` | F-MEMBER-04 | P0-핵심 | 일행 모두 (방장은 409) |
| API-22 | GET | `/api/rooms/{roomId}/place-search?q=&page=` | F-PLACE-01, F-STAY-01 | P0-핵심 | 방장·편집자 |
| API-23 | POST | `/api/rooms/{roomId}/places` | F-PLACE-01, F-PLACE-02 | P0-핵심 | 방장·편집자 |
| API-24 | PATCH | `/api/rooms/{roomId}/places/{placeId}` | F-PLACE-03, F-PLACE-04, F-FOLDER-02, F-SYNC-02, F-SYNC-03 | P0-핵심 | 방장·편집자 |
| API-25 | DELETE | `/api/rooms/{roomId}/places/{placeId}` | F-PLACE-05 | P0-핵심 | 방장·편집자 |
| API-26 | POST | `/api/rooms/{roomId}/tags` | F-PLACE-04 | P0-핵심 | 방장·편집자 |
| API-27 | DELETE | `/api/rooms/{roomId}/tags/{tagId}` | F-PLACE-04 | P0-핵심 | 방장·편집자 |
| API-28 | POST | `/api/rooms/{roomId}/folders` | F-FOLDER-01 | P0-핵심 | 방장·편집자 |
| API-29 | PATCH | `/api/rooms/{roomId}/folders/{folderId}` | F-FOLDER-01 | P0-핵심 | 방장·편집자 |
| API-30 | DELETE | `/api/rooms/{roomId}/folders/{folderId}` | F-FOLDER-03 | P0-핵심 | 방장·편집자 |
| API-31 | POST | `/api/rooms/{roomId}/plan-items` | F-PLAN-01, F-PLAN-05 | P0-핵심 | 방장·편집자 |
| API-32 | PATCH | `/api/rooms/{roomId}/plan-items/{itemId}` | F-PLAN-03, F-SYNC-02, F-SYNC-03 | P0-핵심 | 방장·편집자 |
| API-33 | PUT | `/api/rooms/{roomId}/plan-items/{itemId}/position` | F-PLAN-02, F-SYNC-02, F-SYNC-03 | P0-핵심 | 방장·편집자 |
| API-34 | DELETE | `/api/rooms/{roomId}/plan-items/{itemId}` | F-PLAN-04 | P0-핵심 | 방장·편집자 |
| API-35 | POST | `/api/rooms/{roomId}/undos/{undoId}` | F-SYNC-04 | P0-핵심 | 방장·편집자 |
| API-36 | GET | `/api/rooms/{roomId}/routes?day=` | F-MAP-05 | P0-나머지 | 일행 모두 |
| API-37 | POST | `/api/rooms/{roomId}/videos` | F-VIDEO-01, F-VIDEO-02 | M1 제외 | 방장·편집자 |
| API-38 | POST | `/api/rooms/{roomId}/videos/{videoId}/candidates/{candidateId}/place` | F-VIDEO-03 | M1 제외 | 방장·편집자 |
| API-39 | POST | `/api/rooms/{roomId}/stays` | F-STAY-01, F-STAY-02 | P0-나머지 | 방장·편집자 |
| API-40 | PATCH | `/api/rooms/{roomId}/stays/{stayId}` | F-STAY-01, F-STAY-02 | P0-나머지 | 방장·편집자 |
| API-41 | DELETE | `/api/rooms/{roomId}/stays/{stayId}` | F-STAY-01 | P0-나머지 | 방장·편집자 |
| API-42 | GET | `/api/rooms/{roomId}/changes?before=` | F-SYNC-05 | P0-나머지 | 일행 모두 |
| API-43 | WebSocket | `/api/rooms/{roomId}/ws` | F-SYNC-01, F-MEMBER-01 | P0-핵심 | 일행 모두 |

F-MAP-06과 F-MAP-07은 화면에서만 처리한다. F-SYNC-02와 F-SYNC-03은 새 API가 아니라 고치는 API의 규칙(0.1, 0.6)이다.

## 2. 로그인

### API-01 POST /api/auth/signup — 가입

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| email | string | ○ | 이메일 형식, 255자까지. 앞뒤 공백을 지우고 소문자로 저장 |
| password | string | ○ | 8자 이상 (T-04), 72바이트까지 |
| nickname | string | ○ | 앞뒤 공백을 지우고 2~10자 (T-01~T-03) |

```json
{
  "email": "younghee@example.com",
  "password": "travel2027",
  "nickname": "영희"
}
```

```json
{
  "success": true,
  "data": {
    "id": 1,
    "email": "younghee@example.com",
    "nickname": "영희"
  },
  "error": null
}
```

성공하면 200, 이미 가입한 이메일이면 409. 저장하면 바로 로그인한 상태가 된다.

에러: `INVALID_INPUT`, `CONFLICT`

### API-02 POST /api/auth/login — 로그인

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| email | string | ○ | 비어 있지 않음 |
| password | string | ○ | 비어 있지 않음 |

```json
{
  "email": "younghee@example.com",
  "password": "travel2027"
}
```

```json
{
  "success": true,
  "data": {
    "id": 1,
    "email": "younghee@example.com",
    "nickname": "영희"
  },
  "error": null
}
```

이메일이 없을 때와 비밀번호가 틀렸을 때 응답이 똑같다 (T-06).

에러: `INVALID_INPUT`, `LOGIN_FAILED`

### API-03 POST /api/auth/logout — 로그아웃

```json
{
  "success": true,
  "data": null,
  "error": null
}
```

세션을 지운다.

에러: 공통 오류만

### API-04 GET /oauth2/authorization/{provider} — 카카오·구글 로그인 시작

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| provider (주소) | string | ○ | `kakao` 또는 `google` |

JSON을 돌려주지 않고 그 서비스의 로그인 화면으로 옮긴다. 끝나면 성공과 실패 모두 화면의 `/login`으로 돌아온다. 보던 화면으로 가는 것은 화면이 한다. 떠나기 전에 주소를 기억해 두었다가 로그인에 성공해 돌아오면 그곳으로 옮긴다. 같은 이메일로 이미 가입했으면 주소에 `error=CONFLICT`를 붙이고, 중간에 취소했거나 실패했으면 `error=LOGIN_FAILED`를 붙인다. 지원하지 않는 서비스이거나 앱 키가 설정되지 않았을 때도 `error=LOGIN_FAILED`다. 처음 가입할 때 소셜 이름이 10자를 넘으면 앞 10자만 쓰고, 없거나 2자가 안 되면 임시 닉네임을 넣는다 (T-57). 닉네임은 API-06으로 바꾼다.

에러: `CONFLICT`, `LOGIN_FAILED` (JSON이 아니라 `/login` 주소의 `error`로 알림)

### API-05 GET /api/me — 내 정보

```json
{
  "success": true,
  "data": {
    "id": 1,
    "email": "younghee@example.com",
    "nickname": "영희"
  },
  "error": null
}
```

화면을 처음 열 때 로그인 여부를 확인하는 데 쓴다.

에러: 공통 오류만

### API-06 PATCH /api/me — 닉네임 바꾸기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| nickname | string | ○ | 2~10자 |

```json
{
  "nickname": "영희2"
}
```

```json
{
  "success": true,
  "data": {
    "id": 1,
    "email": "younghee@example.com",
    "nickname": "영희2"
  },
  "error": null
}
```

참여 중인 모든 회의실의 `version`을 올려 다른 사람 화면에도 반영되게 한다. 회의실은 `id`가 작은 것부터 잠근다 (07 1장, T-69).

에러: `INVALID_INPUT`

## 3. 회의실

### API-07 GET /api/rooms — 내 회의실 목록

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": 7,
        "name": "부산 2박",
        "startDate": "2027-02-06",
        "endDate": "2027-02-08",
        "departure": "서울",
        "destination": "부산",
        "transport": "TRAIN",
        "memberCount": 3,
        "myRole": "OWNER",
        "updatedAt": "2026-12-24T06:00:00Z"
      }
    ]
  },
  "error": null
}
```

참여 중(`ACTIVE`)인 회의실만, 최근에 바뀐 순서로. `memberCount`는 참여 중인 일행의 수다. `departure`, `destination`, `transport`는 정하지 않았으면 null이다.

에러: 공통 오류만

### API-08 POST /api/rooms — 회의실 만들기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string | ○ | 1~30자 (T-08, T-09) |
| description | string 또는 null |  | 200자까지 |
| startDate | date 또는 null |  | `endDate`와 함께 있거나 함께 없음 (T-13) |
| endDate | date 또는 null |  | `startDate` 이후, 시작일을 포함해 30일까지 (T-10~T-12) |
| departure | string 또는 null |  | 10자까지 💡 |
| destination | string 또는 null |  | 10자까지 💡 |
| transport | string 또는 null |  | `PLANE`, `TRAIN`, `BUS`, `CAR`, `SHIP` 💡 |

```json
{
  "name": "부산 2박",
  "description": null,
  "startDate": "2027-02-06",
  "endDate": "2027-02-08",
  "departure": "서울",
  "destination": "부산",
  "transport": "TRAIN"
}
```

```json
{
  "success": true,
  "data": {
    "id": 7,
    "version": 1
  },
  "error": null
}
```

한 트랜잭션에서 회의실, 방장, 기본 폴더, 태그 다섯 개, 초대 링크를 함께 만든다.

에러: `INVALID_INPUT`

### API-09 PATCH /api/rooms/{roomId} — 이름·설명·기간 고치기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string |  | 1~30자 (T-08, T-09) |
| description | string 또는 null |  | 200자까지 |
| startDate | date 또는 null |  | `endDate`와 함께 있거나 함께 없음 (T-13) |
| endDate | date 또는 null |  | `startDate` 이후, 시작일을 포함해 30일까지 (T-10~T-12) |
| departure | string 또는 null |  | 10자까지 💡 |
| destination | string 또는 null |  | 10자까지 💡 |
| transport | string 또는 null |  | `PLANE`, `TRAIN`, `BUS`, `CAR`, `SHIP` 💡 |
| ageMs | number |  | 고친 뒤 지난 밀리초. 0 이상. P0-나머지(오프라인)에서 더한다 |

```json
{
  "startDate": "2027-02-06",
  "endDate": "2027-02-07"
}
```

```json
{
  "success": true,
  "data": {
    "id": 7,
    "version": 130,
    "movedItemCount": 2,
    "skippedFields": []
  },
  "error": null
}
```

`startDate`와 `endDate`는 늘 함께 보낸다. 줄어든 날의 항목은 날짜 미정 칸 끝으로 옮긴다 (T-14). 둘 다 `null`이면 기간을 없애고 모든 날의 항목을 일차와 순서대로 날짜 미정 칸 끝으로 옮긴다 (T-58). `movedItemCount`는 옮긴 항목 수이고, 없으면 0이다. 숙소는 기간 밖이 되어도 그대로 둔다 (T-84).

에러: `INVALID_INPUT`

### API-10 POST /api/rooms/{roomId}/delete — 회의실 삭제

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string | ○ | 회의실 이름과 글자까지 같음 (T-16) |

```json
{
  "name": "부산 2박"
}
```

```json
{
  "success": true,
  "data": null,
  "error": null
}
```

딸린 것을 모두 지운다. 되돌릴 수 없다. 여행 계획의 자료를 먼저 지우고 회의실을 지운다 (07 1장, T-59).

에러: `INVALID_INPUT`

### API-11 GET /api/rooms/{roomId}/state?since= — 회의실 상태

처음 열 때, API-43에서 더 큰 버전을 받았을 때, 창으로 돌아왔을 때 부른다. API-43이 끊긴 동안에는 3초마다 부른다 💡.

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| since (주소) | number |  | 화면이 가진 version. 없으면 전체를 보냄 |

바뀐 것이 있거나 `since`가 없으면 전체를 보낸다.

```json
{
  "success": true,
  "data": {
    "changed": true,
    "version": 129,
    "onlineMemberIds": [1, 2],
    "myMemberId": 1,
    "room": {
      "id": 7,
      "name": "부산 2박",
      "description": null,
      "country": "KR",
      "startDate": "2027-02-06",
      "endDate": "2027-02-08",
      "departure": "서울",
      "destination": "부산",
      "transport": "TRAIN",
      "linkRole": "VIEWER"
    },
    "members": [
      { "id": 1, "nickname": "영희", "role": "OWNER", "status": "ACTIVE" },
      { "id": 2, "nickname": "철수", "role": "EDITOR", "status": "ACTIVE" },
      { "id": 3, "nickname": "민수", "role": "VIEWER", "status": "ACTIVE" }
    ],
    "editRequests": [
      { "id": 5, "memberId": 3, "createdAt": "2026-12-24T06:00:00Z" }
    ],
    "myEditRequest": null,
    "folders": [
      { "id": 11, "name": "기본", "isDefault": true }
    ],
    "tags": [
      { "id": 21, "name": "명소", "code": "SIGHT" }
    ],
    "places": [
      {
        "id": 31,
        "folderId": 11,
        "tagId": 21,
        "name": "해운대해수욕장",
        "address": "부산광역시 해운대구",
        "latitude": 35.1587,
        "longitude": 129.1604,
        "description": null,
        "source": "PUBLIC",
        "publicPlaceId": 9001,
        "createdByNickname": "영희"
      }
    ],
    "planItems": [
      { "id": 41, "placeId": 31, "dayNumber": 1, "position": 0, "startTime": "09:30", "memo": null, "createdByNickname": "영희" }
    ]
  },
  "error": null
}
```

바뀐 것이 없으면 `changed`, `version`, `onlineMemberIds`만 채우고 나머지 칸은 `null`로 보낸다 (T-43). 화면은 이때 가지고 있던 내용을 그대로 둔다. 접속한 사람은 버전과 상관없이 바뀌므로 늘 넣는다.

```json
{
  "success": true,
  "data": {
    "changed": false,
    "version": 128,
    "onlineMemberIds": [1, 2],
    "myMemberId": null,
    "room": null,
    "members": null,
    "editRequests": null,
    "myEditRequest": null,
    "folders": null,
    "tags": null,
    "places": null,
    "planItems": null
  },
  "error": null
}
```

`editRequests`는 답을 기다리는(`PENDING`) 요청만, 방장에게만 채워 보낸다. 다른 사람에게는 빈 배열이다 (X-10). 요청한 사람의 닉네임은 `memberId`로 `members`에서 찾는다. `members`에는 참여 중(`ACTIVE`)인 사람만 넣으므로 `status`는 늘 `ACTIVE`다 (T-70). `createdByNickname`은 담은 사람이 나가거나 내보내져도 그대로 보낸다 (T-26). `publicPlaceId`는 직접 찍은 핀이면 null이다. 일차 배지와 핀 색은 화면이 `planItems`로 계산한다. `onlineMemberIds`는 API-43으로 연결된 사람이다. `stays`는 P0-나머지에서 더하며 모양은 0.5에 있다.

`myEditRequest`는 뷰어에게 자기가 보낸 편집 권한 요청 가운데 가장 나중 것의 상태를 알려 준다. 모양은 제안이다 💡. 그 요청이 `PENDING`(기다리는 중)이나 `REJECTED`(거절됨)일 때만 채운다. 요청한 적이 없거나, 가장 나중 요청이 `APPROVED`·`CANCELED`이거나, 지금 뷰어가 아니면 `null`이다. 다른 사람의 요청은 담지 않는다. `REJECTED`는 다음 요청을 보낼 때까지 남아, 편집자가 됐다가 뷰어로 돌아오거나 다시 들어와도 온다. 화면은 기다리던 요청이 거절로 바뀔 때만 알린다. 방장이 거절하면 `version`이 오르므로 화면은 API-43 신호를 받고 새 상태를 가져간다.

```json
{ "id": 5, "status": "REJECTED" }
```

에러: 공통 오류만

### API-43 WebSocket /api/rooms/{roomId}/ws — 바뀐 것 알리기

서버가 화면에 보내는 신호는 아래 하나뿐이다. 0.2의 공통 응답으로 감싸지 않는다. 화면은 이 연결로 아무것도 보내지 않으며, 저장은 다른 API로 한다. 모양은 제안이다 💡.

```json
{
  "version": 129,
  "onlineMemberIds": [1, 2]
}
```

**연결할 때**: 로그인(401) → 일행인지(404) → 요청한 사이트 주소(`Origin`)가 우리 프론트인지(403)를 확인하고, 하나라도 어긋나면 연결하지 않는다 (X-14, X-15). 다른 사이트가 이용자의 쿠키로 연결하는 것을 막기 위해서다. CSRF 토큰은 받지 않는다.

**서버가 신호를 보내는 때**

- 연결된 직후 그 화면에. 먼저 연결을 목록에 넣고 버전을 읽어, 그사이의 변경을 놓치지 않는다 (T-79).
- `version`이 오른 트랜잭션이 커밋된 뒤, 그 회의실의 모든 연결에 (T-77). 되돌려진 저장은 알리지 않는다 (T-78).
- 접속한 사람이 늘거나 줄었을 때, 그 회의실의 모든 연결에 (T-80).

신호를 보내지 못해도 저장은 성공이다. 느린 연결 하나가 저장이나 다른 사람의 신호를 막지 않게 한다. 연결이 살아 있는지 30초마다 ping을 보내고, 답이 없으면 끊는다 💡.

**서버가 연결을 끊는 때**: 내보내거나 스스로 나간 사람의 연결 (X-16), 삭제된 회의실의 모든 연결.

**화면이 하는 일**

- 받은 `version`이 자기 것보다 클 때만 API-11을 부른다. 받는 중에 더 큰 버전이 오면 끝난 뒤 한 번 더 부른다. 늦게 온 옛 응답으로 화면을 되돌리지 않는다.
- 연결이 안 되거나 끊기면 먼저 API-11을 부른다. 401이면 로그인 화면으로, 404면 안내 화면으로 보낸다. 성공하면 다시 연결하며, 실패할 때마다 간격을 늘린다(1초부터 30초까지 💡).
- 회의실을 떠나거나 로그아웃하면 연결을 닫는다.

에러: 연결 전에 401 `AUTH_REQUIRED`, 404 `NOT_FOUND`, 403 `FORBIDDEN`

## 4. 초대와 일행

### API-12 GET /api/rooms/{roomId}/invite — 초대 링크 보기

```json
{
  "success": true,
  "data": {
    "code": "Xk3v9Qp2Lm8Rt5Wz7Ya1Bc",
    "expired": false,
    "linkRole": "VIEWER"
  },
  "error": null
}
```

만료됐으면 `code`가 null이고 `expired`가 true다. 주소는 화면이 `code`로 만든다.

에러: 공통 오류만

### API-13 POST /api/rooms/{roomId}/invite — 새 링크 만들기

```json
{
  "success": true,
  "data": {
    "code": "Pq7n2Zs4Hd9Kf6Tb1Ue3Gj",
    "expired": false,
    "linkRole": "VIEWER"
  },
  "error": null
}
```

쓸 수 있는 링크가 있으면 만들지 않는다 (T-19).

에러: `CONFLICT`

### API-14 PATCH /api/rooms/{roomId}/link-role — 링크로 들어온 사람의 권한 정하기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| role | string | ○ | `EDITOR` 또는 `VIEWER` |

```json
{
  "role": "EDITOR"
}
```

```json
{
  "success": true,
  "data": {
    "id": 7,
    "version": 130
  },
  "error": null
}
```

이미 들어온 사람의 권한은 바꾸지 않는다 (T-24).

에러: `INVALID_INPUT`

### API-15 GET /api/invites/{code} — 입장 전 확인

```json
{
  "success": true,
  "data": {
    "roomName": "부산 2박"
  },
  "error": null
}
```

회의실 이름만 알려 준다 (X-11). 없는 코드는 404, 만료되거나 바뀐 코드는 410. 다만 로그인한 사람이 이미 그 회의실의 일행이면 만료되거나 바뀐 코드여도 성공으로 답한다 (T-60). 로그인하지 않은 사람이 410을 받으면 화면은 안내와 함께 로그인 버튼을 보여 주고, 로그인한 뒤 이 API를 다시 부른다.

에러: `NOT_FOUND`, `INVITE_EXPIRED`

### API-16 POST /api/invites/{code}/join — 입장하기

```json
{
  "success": true,
  "data": {
    "roomId": 7
  },
  "error": null
}
```

코드가 있는지(404) → 회의실 줄 잠그기 → 이미 일행이면 만료되었어도 그대로 성공 (T-23, T-60) → 만료되거나 바뀌었는지(410) → 8명 확인 (T-21, T-22). 나갔던 사람은 있던 줄을 다시 쓰고 지금의 링크 권한으로 들어온다.

에러: `NOT_FOUND`, `INVITE_EXPIRED`, `ROOM_FULL`

### API-17 POST /api/rooms/{roomId}/edit-requests — 편집 권한 요청

```json
{
  "success": true,
  "data": {
    "id": 5,
    "version": 129
  },
  "error": null
}
```

답을 기다리는 요청이 있으면 409 (T-25).

에러: `CONFLICT`

### API-18 PATCH /api/rooms/{roomId}/edit-requests/{requestId} — 요청 허용·거절

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| approve | boolean | ○ | true면 허용, false면 거절 |

```json
{
  "approve": true
}
```

```json
{
  "success": true,
  "data": {
    "id": 5,
    "version": 129
  },
  "error": null
}
```

허용하면 그 일행의 권한을 `EDITOR`로 바꾼다. 이미 답했거나, 나가거나 권한이 바뀌어 끝난 요청이면 409.

에러: `INVALID_INPUT`, `CONFLICT`

### API-19 PATCH /api/rooms/{roomId}/members/{memberId} — 일행 권한 바꾸기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| role | string | ○ | `EDITOR` 또는 `VIEWER` |

```json
{
  "role": "VIEWER"
}
```

```json
{
  "success": true,
  "data": {
    "id": 2,
    "version": 129
  },
  "error": null
}
```

방장 자신의 권한은 바꿀 수 없다 (409). 답을 기다리는 요청이 있는 뷰어를 `EDITOR`로 바꾸면 그 요청을 `APPROVED`로 끝낸다 (T-62).

에러: `INVALID_INPUT`, `CONFLICT`

### API-20 DELETE /api/rooms/{roomId}/members/{memberId} — 내보내기

```json
{
  "success": true,
  "data": {
    "id": 2,
    "version": 129
  },
  "error": null
}
```

상태를 `REMOVED`로 바꾸고, 같은 트랜잭션에서 전 링크를 막고 새 링크를 만든다 (T-20). 방장 자신은 내보낼 수 없다 (409). 답을 기다리는 요청이 있으면 `CANCELED`로 끝낸다.

에러: `CONFLICT`

### API-21 DELETE /api/rooms/{roomId}/members/me — 스스로 나가기

```json
{
  "success": true,
  "data": null,
  "error": null
}
```

상태를 `LEFT`로 바꾼다. 답을 기다리는 요청이 있으면 `CANCELED`로 끝낸다 (T-61). 방장이면 403이 아니라 409이고 (T-27), `message`는 「방장은 나갈 수 없습니다. 회의실 삭제만 할 수 있습니다.」다.

에러: `CONFLICT`

## 5. 후보지, 태그, 폴더

### API-22 GET /api/rooms/{roomId}/place-search?q=&page= — 장소 검색

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| q (주소) | string | ○ | 1~50자. 띄어쓰기와 기호를 빼고 한 글자 이상 💡 |
| page (주소) | number |  | 1부터. 기본 1 |
| south, west, north, east (주소) | number |  | 보고 있는 지도의 범위. 넷을 함께 보낸다. 2단계에서 더한다 💡 |
| latitude, longitude (주소) | number |  | 현재 위치. 둘을 함께 보낸다. 2단계에서 더한다 💡 |

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "publicPlaceId": 9001,
        "name": "해운대해수욕장",
        "address": "부산광역시 해운대구",
        "latitude": 35.1587,
        "longitude": 129.1604,
        "alreadyAdded": false
      }
    ],
    "hasNext": false
  },
  "error": null
}
```

우리 DB의 공공 자료(`public_places`)에서 찾는다. 외부 API를 부르지 않는다. 검색어와 이름에서 띄어쓰기와 기호를 빼고, 이름에 검색어가 들어 있으면 찾은 것으로 본다 💡. 이름이 검색어로 시작하는 것을 먼저, 그다음 이름 순서로 한 번에 15개씩 보낸다 💡. 영업하지 않는 곳은 뺀다 (T-76). `address`는 자료에 없으면 null이다. `alreadyAdded`는 이 회의실에 지우지 않은 후보지로 있으면 true다. 결과가 없으면 `items`가 빈 배열이고, 화면은 「지도에 직접 찍기」를 보여 준다.

**2단계에서 더하는 것** (T-85~T-88). 그전에는 이름으로만 찾는다.

- 띄어 쓴 단어가 저마다 이름, 주소, 종류 중 하나에 맞는 곳도 찾는다 💡. 「제주도」는 주소의 「제주」로 본다 💡.
- 종류로 알아듣는 말 💡: 카페·커피숍·커피는 카페, 맛집·음식점·식당은 음식점, 명소·관광지는 명소.
- 종류만 적었으면 지도 범위 안에서 그 종류와 이름에 그 말이 든 곳을 찾아 가운데에서 가까운 순서로 보낸다. 범위 안에 하나도 없으면 범위 밖에서 가까운 순서로 보낸다.
- 「근처」는 검색어에서 빼고, 현재 위치에서 가까운 순서로 보낸다. 현재 위치가 없으면 지도 범위의 가운데를 쓴다. 이용자가 위치를 거절했거나 제주 밖이면 화면이 현재 위치를 보내지 않는다. 「근처」를 빼고 남는 말이 없으면 400과 「무엇을 찾을지 적어 주세요」를 보낸다.
- 지역이나 가게 이름을 적었으면 지도 범위로 거르지 않는다.
- 범위와 현재 위치를 모두 보내지 않으면 위치 없이 찾아 1단계와 같은 순서로 보낸다 💡.
- 범위나 위치를 일부만 보내거나 값이 틀리면 400 💡. 현재 위치는 저장하지 않고 로그에도 남기지 않는다 💡. 주소에 들어가므로, 배포한 서버의 접속 기록에서도 `latitude`와 `longitude`를 뺀다.

에러: `INVALID_INPUT`

### API-23 POST /api/rooms/{roomId}/places — 후보지 담기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| type | string | ○ | `PUBLIC` 또는 `PIN` |
| publicPlaceId | number |  | `PUBLIC`이면 필수. 이미 담은 곳이면 409 (T-29) |
| name | string |  | `PIN`이면 필수. 1~100자 (T-30) |
| latitude | number |  | `PIN`이면 필수. -90~90 (T-81) |
| longitude | number |  | `PIN`이면 필수. -180~180 (T-31) |
| description | string 또는 null |  | 500자까지 |
| tagId | number |  | 이 회의실의 태그. 없으면 자동으로 정하고, `PIN`은 기타 |
| folderId | number |  | 이 회의실의 폴더. 없으면 기본 폴더 |

```json
{
  "type": "PUBLIC",
  "publicPlaceId": 9001,
  "folderId": 11
}
```

직접 찍은 핀은 사람이 적은 값을 보낸다.

```json
{
  "type": "PIN",
  "name": "친구네 집",
  "latitude": 35.1601,
  "longitude": 129.165,
  "description": null,
  "tagId": 21,
  "folderId": 11
}
```

```json
{
  "success": true,
  "data": {
    "id": 31,
    "version": 129
  },
  "error": null
}
```

`PUBLIC`이면 서버가 `publicPlaceId`로 공공 자료의 이름·주소·좌표를 넣는다 (T-28). 공공 자료의 이름은 100자를 넘어도 자르지 않는다 (T-66). 이때 요청에 이름이나 좌표가 있어도 쓰지 않는다. 없는 `publicPlaceId`면 404다.

에러: `INVALID_INPUT`, `CONFLICT`

### API-24 PATCH /api/rooms/{roomId}/places/{placeId} — 후보지 고치기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string |  | 1~100자 |
| description | string 또는 null |  | 500자까지 |
| tagId | number |  | 이 회의실의 태그 |
| folderId | number |  | 이 회의실의 폴더 |
| latitude | number |  | `longitude`와 함께 (T-31) |
| longitude | number |  | `latitude`와 함께 |
| ageMs | number |  | 고친 뒤 지난 밀리초. 0 이상. P0-나머지(오프라인)에서 더한다 |

```json
{
  "name": "해운대 바다",
  "tagId": 21
}
```

```json
{
  "success": true,
  "data": {
    "id": 31,
    "version": 130,
    "skippedFields": []
  },
  "error": null
}
```

보낸 칸만 바꾼다.

에러: `INVALID_INPUT`

### API-25 DELETE /api/rooms/{roomId}/places/{placeId} — 후보지 삭제

```json
{
  "success": true,
  "data": {
    "undoId": 301,
    "version": 130
  },
  "error": null
}
```

담긴 일정 항목도 같은 삭제 기록으로 함께 숨긴다 (T-34).

에러: 공통 오류만

### API-26 POST /api/rooms/{roomId}/tags — 태그 만들기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string | ○ | 1~10자. 회의실 안에서 겹치지 않음 |

```json
{
  "name": "야경"
}
```

```json
{
  "success": true,
  "data": {
    "id": 26,
    "version": 129
  },
  "error": null
}
```

핀 모양은 `CUSTOM`이다.

에러: `INVALID_INPUT`, `CONFLICT`

### API-27 DELETE /api/rooms/{roomId}/tags/{tagId} — 태그 삭제

```json
{
  "success": true,
  "data": {
    "version": 130
  },
  "error": null
}
```

달려 있던 후보지는 기타로 바꾼다 (T-32). 삭제해서 숨긴 후보지도 함께 바꾼다 (T-63). 처음부터 있는 태그는 409 (T-33). 되돌릴 수 없다.

에러: `CONFLICT`

### API-28 POST /api/rooms/{roomId}/folders — 폴더 만들기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string | ○ | 1~30자 |

```json
{
  "name": "맛집"
}
```

```json
{
  "success": true,
  "data": {
    "id": 12,
    "version": 129
  },
  "error": null
}
```

에러: `INVALID_INPUT`, `CONFLICT`(이 회의실에 같은 이름의 폴더가 있음)

### API-29 PATCH /api/rooms/{roomId}/folders/{folderId} — 폴더 이름 바꾸기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string | ○ | 1~30자 |
| ageMs | number |  | 고친 뒤 지난 밀리초. 0 이상. P0-나머지(오프라인)에서 더한다 |

```json
{
  "name": "부산 맛집"
}
```

```json
{
  "success": true,
  "data": {
    "id": 12,
    "version": 130,
    "skippedFields": []
  },
  "error": null
}
```

에러: `INVALID_INPUT`, `CONFLICT`(이 회의실에 같은 이름의 폴더가 있음)

### API-30 DELETE /api/rooms/{roomId}/folders/{folderId} — 폴더 삭제

```json
{
  "success": true,
  "data": {
    "undoId": 302,
    "version": 130
  },
  "error": null
}
```

든 후보지와 그 일정 항목도 같은 삭제 기록으로 함께 숨긴다 (T-35). 기본 폴더는 409 (T-36).

에러: `CONFLICT`

## 6. 일정과 지도

### API-31 POST /api/rooms/{roomId}/plan-items — 날짜에 담기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| placeId | number | ○ | 이 회의실의 후보지 |
| dayNumber | number 또는 null |  | 1부터 여행 일수까지 (T-38). null이면 날짜 미정 칸 |
| beforeItemId | number 또는 null |  | 이 항목 앞에 놓음. null이거나 그날에 없는 항목이면 맨 끝 (T-39, T-67) |

```json
{
  "placeId": 31,
  "dayNumber": 1,
  "beforeItemId": null
}
```

```json
{
  "success": true,
  "data": {
    "id": 41,
    "version": 129
  },
  "error": null
}
```

같은 날에 같은 후보지를 여러 번 담을 수 있다 (T-37).

에러: `INVALID_INPUT`

### API-32 PATCH /api/rooms/{roomId}/plan-items/{itemId} — 시작 시각·메모 고치기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| startTime | time 또는 null |  | `HH:mm` |
| memo | string 또는 null |  | 500자까지 (T-41) |
| ageMs | number |  | 고친 뒤 지난 밀리초. 0 이상. P0-나머지(오프라인)에서 더한다 |

```json
{
  "startTime": "09:30",
  "memo": "일출 보기"
}
```

```json
{
  "success": true,
  "data": {
    "id": 41,
    "version": 130,
    "skippedFields": []
  },
  "error": null
}
```

시각을 바꿔도 순서는 그대로다.

에러: `INVALID_INPUT`

### API-33 PUT /api/rooms/{roomId}/plan-items/{itemId}/position — 순서·날짜 바꾸기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| dayNumber | number 또는 null |  | 1부터 여행 일수까지 (T-38). null이면 날짜 미정 칸 |
| beforeItemId | number 또는 null |  | 이 항목 앞에 놓음. null이거나 그날에 없는 항목이면 맨 끝 (T-39, T-67) |
| ageMs | number |  | 고친 뒤 지난 밀리초. 0 이상. P0-나머지(오프라인)에서 더한다 |

```json
{
  "dayNumber": 2,
  "beforeItemId": 45
}
```

```json
{
  "success": true,
  "data": {
    "id": 41,
    "version": 130,
    "skippedFields": []
  },
  "error": null
}
```

몇 번째인지가 아니라 어느 항목 앞인지를 보낸다. 지워졌거나, 다른 날에 있거나, 다른 회의실의 항목이면 고른 날의 맨 끝에 놓는다 (T-39, T-67). 같은 날에서 자기 자신을 보내면 순서를 그대로 둔다 (T-68). 옮긴 뒤 떠난 날과 도착한 날의 `position`을 0부터 다시 매긴다. 늦게 도착한 옛 요청이면 옮기지 않고 `skippedFields`에 `position`을 적는다.

에러: `INVALID_INPUT`

### API-34 DELETE /api/rooms/{roomId}/plan-items/{itemId} — 일정에서 빼기

```json
{
  "success": true,
  "data": {
    "undoId": 303,
    "version": 130
  },
  "error": null
}
```

후보지는 폴더에 남는다 (T-42).

에러: 공통 오류만

### API-35 POST /api/rooms/{roomId}/undos/{undoId} — 삭제 되돌리기

```json
{
  "success": true,
  "data": {
    "version": 131
  },
  "error": null
}
```

내가 지운 것만 되돌린다. 남이 지운 것이면 404, 이미 되돌렸으면 409 (T-49). 뺀 일정의 후보지가 지워져 있거나 (T-64), 지운 곳과 같은 `publicPlaceId`를 다시 담았으면 (T-65) 409다. 폴더를 되돌리면 함께 숨긴 후보지와 일정 항목도 돌아온다. 이때 같은 `publicPlaceId`를 다시 담은 후보지는 409 없이 그것만 빼고 되돌린다 (T-89, T-90). 되돌리는 폴더와 이름이 같은 폴더가 있으면 409 없이 그 폴더에 합친다 (윈도우 파일 탐색기의 폴더 합치기에서 따옴). 있던 폴더가 없어졌으면 기본 폴더로, 날짜가 줄었으면 날짜 미정 칸으로 돌려놓는다. 순서는 그날 전체를 다시 매긴다.

에러: `CONFLICT`

### API-36 GET /api/rooms/{roomId}/routes?day= — 그날의 이동 경로

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| day (주소) | number | ○ | 1부터 여행 일수까지 |

```json
{
  "success": true,
  "data": {
    "segments": [
      {
        "fromItemId": 41,
        "toItemId": 45,
        "type": "ROAD",
        "path": [
          [129.1604, 35.1587],
          [129.1186, 35.1532]
        ],
        "distanceMeters": 5200,
        "durationSeconds": 900
      }
    ]
  },
  "error": null
}
```

`path`는 [경도, 위도] 순서다. 받지 못한 구간은 `type`이 `STRAIGHT`이고 거리와 시간이 null이다. 그래서 카카오모빌리티가 응답하지 않아도 오류를 내지 않는다. 받은 경로는 저장하지 않는다.

에러: `INVALID_INPUT`

## 7. 유튜브(M1 제외)와 숙소

> **API-37과 API-38은 마일스톤 1에서 만들지 않는다.** 나중에 다시 검토할 때를 위한 기록이다. 번호는 다른 API에 재사용하지 않는다. 숙소(API-39~API-41)는 그대로 P0-나머지다.

### API-37 POST /api/rooms/{roomId}/videos — 유튜브 영상 등록 (M1 제외)

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| url | string | ○ | 유튜브 일반 영상이나 쇼츠 주소 (T-50) |

```json
{
  "url": "https://www.youtube.com/watch?v=abcdefghijk"
}
```

```json
{
  "success": true,
  "data": {
    "id": 61,
    "version": 129,
    "status": "WAITING"
  },
  "error": null
}
```

같은 영상이면 새로 만들지 않고 있던 것을 돌려준다 (T-51). 하루 10개까지 (T-52). 비공개이거나 지워진 영상은 400이고 `fieldErrors`에 이유를 적는다. 분석은 뒤에서 하고 결과는 API-11로 받는다. 이 기능을 만들 때 API-11에 아래를 더한다. `placeId`가 있으면 이미 후보지로 담은 것이다.

```json
{
  "videos": [
    { "id": 61, "youtubeId": "abcdefghijk", "title": "부산 여행 브이로그", "status": "DONE", "failMessage": null, "candidates": [
      { "id": 71, "name": "광안리해수욕장", "address": "부산광역시 수영구", "evidence": "설명란에 적힌 장소", "seconds": 95, "publicPlaceId": 9002, "placeId": null }
    ] }
  ]
}
```

에러: `INVALID_INPUT`, `LIMIT_EXCEEDED`, `EXTERNAL_API_FAILED`

### API-38 POST /api/rooms/{roomId}/videos/{videoId}/candidates/{candidateId}/place — 영상에서 찾은 곳 담기 (M1 제외)

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| folderId | number |  | 이 회의실의 폴더. 없으면 기본 폴더 |
| name | string |  | 고쳤을 때만. 1~100자 |
| latitude | number |  | 고쳤을 때만. `longitude`와 함께 |
| longitude | number |  | 고쳤을 때만 |

```json
{
  "folderId": 11
}
```

```json
{
  "success": true,
  "data": {
    "id": 32,
    "version": 129
  },
  "error": null
}
```

위치를 못 찾은 곳은 지도에서 찍은 `latitude`와 `longitude`를 함께 보내야 하고, 없으면 400이다. 이미 담은 곳이면 409.

에러: `INVALID_INPUT`, `CONFLICT`

### API-39 POST /api/rooms/{roomId}/stays — 숙소 등록

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| type | string | ○ | `PUBLIC` 또는 `PIN` |
| publicPlaceId | number |  | `PUBLIC`이면 필수 |
| name | string |  | `PIN`이면 필수. 1~100자 |
| latitude | number |  | `PIN`이면 필수 |
| longitude | number |  | `PIN`이면 필수 |
| checkIn | date | ○ | 여행 시작일부터 (T-82) |
| checkOut | date | ○ | `checkIn`보다 뒤 (T-54), 여행 종료일까지 (T-82) |

```json
{
  "type": "PIN",
  "name": "광안리 숙소",
  "latitude": 35.1532,
  "longitude": 129.1186,
  "checkIn": "2027-02-06",
  "checkOut": "2027-02-08"
}
```

```json
{
  "success": true,
  "data": {
    "id": 51,
    "version": 129,
    "overlapIds": []
  },
  "error": null
}
```

겹쳐도 저장하고 `overlapIds`로 알린다 (T-55, T-56). 여행 기간이 없는 회의실이면 409 (T-83).

에러: `INVALID_INPUT`, `CONFLICT`

### API-40 PATCH /api/rooms/{roomId}/stays/{stayId} — 숙소 고치기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| name | string |  | 1~100자 |
| latitude | number |  | `longitude`와 함께 |
| longitude | number |  | `latitude`와 함께 |
| checkIn | date |  | `checkOut`과 함께, 여행 시작일부터 (T-82) |
| checkOut | date |  | `checkIn`보다 뒤, 여행 종료일까지 (T-82) |
| ageMs | number |  | 고친 뒤 지난 밀리초. 0 이상. P0-나머지(오프라인)에서 더한다 |

```json
{
  "checkIn": "2027-02-06",
  "checkOut": "2027-02-07"
}
```

```json
{
  "success": true,
  "data": {
    "id": 51,
    "version": 130,
    "overlapIds": [],
    "skippedFields": []
  },
  "error": null
}
```

여행 기간은 날짜를 고칠 때만 확인한다. 여행 기간이 없는 회의실에서 날짜를 고치면 409.

에러: `INVALID_INPUT`, `CONFLICT`

### API-41 DELETE /api/rooms/{roomId}/stays/{stayId} — 숙소 삭제

```json
{
  "success": true,
  "data": {
    "undoId": 304,
    "version": 130
  },
  "error": null
}
```

에러: 공통 오류만

## 8. 변경 기록

### API-42 GET /api/rooms/{roomId}/changes?before= — 변경 기록 보기

| 요청 | 타입 | 필수 | 검증 |
|---|---|---|---|
| before (주소) | number |  | 이 번호보다 오래된 기록을 보냄. 없으면 가장 최근부터 |

```json
{
  "success": true,
  "data": {
    "items": [
      {
        "id": 502,
        "memberId": 2,
        "nickname": "철수",
        "action": "UPDATE",
        "targetType": "PLAN_ITEM",
        "targetId": 41,
        "targetName": "해운대해수욕장",
        "field": "memo",
        "oldValue": "일출 보기",
        "newValue": "점심 먹고 산책",
        "changedAt": "2026-12-24T06:00:00Z"
      },
      {
        "id": 501,
        "memberId": 1,
        "nickname": "영희",
        "action": "MOVE",
        "targetType": "PLAN_ITEM",
        "targetId": 41,
        "targetName": "해운대해수욕장",
        "field": "dayNumber",
        "oldValue": null,
        "newValue": "1",
        "changedAt": "2026-12-24T05:58:00Z"
      }
    ],
    "hasNext": false
  },
  "error": null
}
```

번호가 큰 것부터 한 번에 50개씩 보낸다 💡. 다음 쪽은 마지막 항목의 `id`를 `before`로 보낸다. `oldValue`와 `newValue`는 늘 문자열이거나 null이고, 뜻은 `field`로 정해진다 (07 4.6). `field`는 `name`, `description`, `location`, `folderId`, `tagId`, `startDate`, `endDate`, `departure`, `destination`, `transport`, `dayNumber`, `startTime`, `memo` 가운데 하나이고, 고치거나 옮긴 기록이 아니면 null이다. `folderId`와 `tagId`의 값은 번호가 아니라 그때의 이름이다. `targetName`은 바꾼 뒤의 이름이다. `nickname`은 지금 닉네임이며, 나가거나 내보낸 사람도 보낸다. `memberId`는 API-11의 `members`의 `id`와 같은 일행 번호다. 닉네임이 겹쳐도 사람을 구분하는 데 쓰며, `members`에 없으면 나가거나 내보낸 사람이다. API-11에는 기록을 넣지 않는다. 화면은 목록을 열 때 부르고, 열어 둔 동안 `version`이 바뀌면 첫 쪽을 다시 부른다 💡.

에러: `INVALID_INPUT`

## 9. 권한·격리·인증 테스트 (X-xx)

07 7장의 시드를 쓴다. 영희는 방장, 철수는 편집자, 민수는 뷰어이고, 지수는 다른 회의실의 방장이다.

| ID | 요청 | 기대 |
|---|---|---|
| X-01 | 지수가 부산 회의실의 API-11을 부름 | 404 `NOT_FOUND` |
| X-02 | 지수가 API-07을 부름 | 부산 회의실이 섞이지 않음 |
| X-03 | 민수(뷰어)가 API-23으로 후보지를 담음 | 403 `FORBIDDEN`, 후보지 수 그대로 |
| X-04 | 철수(편집자)가 API-10, API-13, API-20을 부름 | 모두 403 `FORBIDDEN`, 회의실·링크·일행 그대로 |
| X-05 | 로그인하지 않고 API-08을 부름 | 401 `AUTH_REQUIRED`, 저장 안 됨 |
| X-06 | 영희가 `X-XSRF-TOKEN` 없이 API-08을 부름 | 403 `FORBIDDEN`, 저장 안 됨 |
| X-07 | 내보낸 사람이 열어 둔 화면에서 API-32로 메모를 고침 | 404 `NOT_FOUND`, 메모 그대로 |
| X-08 | 지수가 자기 회의실 주소에 부산 회의실의 `placeId`를 넣어 API-24를 부름 | 404 `NOT_FOUND`, 후보지 그대로 |
| X-09 | 영희가 API-23 본문에 지수 회의실의 `folderId`를 넣음 | 404 `NOT_FOUND`, 저장 안 됨 |
| X-10 | 민수가 편집 권한을 요청한 뒤 철수가 API-11을 부름 | `editRequests`가 빈 배열 |
| X-11 | 로그인하지 않고 API-15를 부름 | 회의실 이름만 있고 일행·기간·일정은 없음 |
| X-12 | 영희가 API-08 본문에 `"userId": 4`를 넣음 | 무시하고 방장은 영희 |
| X-13 | 지수가 부산 회의실의 API-42를 부름 | 404 `NOT_FOUND` |
| X-14 | 로그인하지 않은 사람 / 지수가 부산 회의실의 API-43에 연결 | 401 / 404. 연결되지 않고 신호도 오지 않음 |
| X-15 | 영희의 쿠키로 다른 사이트 주소(`Origin`)에서 API-43에 연결 | 403. 연결되지 않음 |
| X-16 | 연결되어 있던 철수를 내보냄 | 연결이 끊기고, 다시 연결하면 404 |

## 10. 결정 필요 (❓)

| ❓ | 내용 | 결정 이슈 |
|---|---|---|
| ❓1 | 영상 20개 중 몇 개를 맞혀야 자동 추출을 쓰나 (F-VIDEO-02). M1 제외라 지금은 정하지 않는다. 유튜브를 만들 때 정한다 | |
| ❓2 | 폐지. 카카오 결과와 맞춰 보지 않으므로 필요 없다 | |
| ❓3 | 시드와 시연 지역을 제주로 바꾸나, 부산 자료도 받나 (07 7장). 공공 자료는 제주부터 넣는다 | |
