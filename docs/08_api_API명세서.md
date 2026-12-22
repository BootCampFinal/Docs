# 08 API 명세서

> 화면과 서버 사이의 약속. API 번호와 오류 코드의 원본이다. 공통 규칙과 목록은 이 파일에, API별 요청과 응답은 `08_api/`에 있다.

상태: 1차본 (2026-12-22, 팀 확인 전)
표기: 💡 = 제안값, ❓ = 정해지지 않음

## 0. 공통 규칙

### 0.1 주소와 형식

- 모든 주소는 `/api/v1`로 시작한다.
- 요청과 응답은 JSON이다. 파일을 올리는 API-20만 `multipart/form-data`를 받는다.
- 칸 이름은 `camelCase`, 날짜는 `2027-02-01`, 시각은 `2027-02-01T09:30:00Z` 형식이다.
- 번호(`id`)는 숫자다. `placeId`는 구글 장소 ID(문자열)이고, 우리 DB의 장소 번호는 `id`다.

### 0.2 응답 형식

성공하면 `data` 하나를 담아 보낸다.

```json
{ "data": { "id": 1, "name": "부산 여행" } }
```

실패하면 `error` 하나를 담아 보낸다. `details`는 입력 검사에 걸린 칸이 있을 때만 채운다.

```json
{ "error": { "code": "VALIDATION_FAILED", "message": "종료일은 시작일보다 앞설 수 없어요.", "details": [ { "field": "endDate", "reason": "BEFORE_START" } ] } }
```

화면은 `code`로 판단하고, `message`는 그대로 보여 줄 수 있는 한국어 문장이다.

### 0.3 인증

`Authorization: Bearer <토큰>` 머리말을 쓴다. 토큰은 두 가지다. 💡 둘 다 서명된 토큰(JWT)이다.

| 토큰 | 받는 곳 | 쓸 수 있는 곳 |
|---|---|---|
| 계정 토큰 | API-01, API-02 | 내 방 목록, 방 만들기, 내가 방장인 방의 모든 API |
| 참여 토큰 | API-08 | 그 방 하나의 API |

권한 칸의 뜻: `없음` = 토큰 없이 부를 수 있다, `계정` = 계정 토큰만, `참여자` = 그 방의 방장(계정 토큰)이나 참여자(참여 토큰).

참여자가 아닌 방의 번호로 부르면 권한 오류가 아니라 `ROOM_NOT_FOUND`(404)로 답한다(04 G-03).

### 0.4 오류 코드

| HTTP | 코드 | 언제 |
|---|---|---|
| 400 | `VALIDATION_FAILED` | 입력 형식이나 범위가 틀림 |
| 401 | `UNAUTHENTICATED` | 토큰이 없거나 만료됨 |
| 403 | `FORBIDDEN` | 방장만 할 수 있는 일을 참여자가 함 |
| 404 | `ROOM_NOT_FOUND` | 방이 없거나 참여자가 아님 |
| 404 | `INVITE_NOT_FOUND` | 초대 코드가 없음 |
| 404 | `PLACE_NOT_FOUND` | 장소가 없거나 지워짐 |
| 404 | `JOB_NOT_FOUND` | 분석 작업이 없음 |
| 404 | `CANDIDATE_NOT_FOUND` | 후보가 없음 |
| 409 | `EMAIL_TAKEN` | 이미 가입한 이메일 |
| 409 | `NICKNAME_TAKEN` | 방 안에 같은 닉네임이 있음 |
| 409 | `ROOM_FULL` | 방 인원이 가득 참 |
| 409 | `PLACE_ALREADY_SAVED` | 이미 방에 담긴 장소 |
| 413 | `FILE_TOO_LARGE` | 파일이 크기 제한을 넘음 |
| 422 | `UNSUPPORTED_LINK` | 유튜브가 아닌 주소 |
| 422 | `UNSUPPORTED_FILE` | 받지 않는 파일 형식 |
| 422 | `MEDIA_NOT_ACCESSIBLE` | 비공개이거나 없는 영상 |
| 422 | `PLACE_OUT_OF_REGION` | 여행 지역에서 먼 장소. `confirmOutOfRegion`을 넣어 다시 보내면 담긴다 |
| 429 | `TOO_MANY_REQUESTS` | 💡 짧은 시간에 너무 많이 부름 |
| 502 | `PLACE_SEARCH_FAILED` | 장소 검색이 응답하지 않음 |
| 502 | `AI_FAILED` | Gemini가 응답하지 않음 |

### 0.5 값 목록

| 이름 | 값 |
|---|---|
| 지역 `region` | `KR`, `JP` |
| 분류 `category` | `ATTRACTION`(명소), `LODGING`(숙소), `FOOD`(음식점) |
| 담은 경로 `source` | `SEARCH`, `YOUTUBE`, `PHOTO`, `FILE`, `RELATED` |
| 참여자 역할 `role` | `OWNER`(방장), `GUEST`(참여자) |
| 작업 종류 `kind` | `YOUTUBE`, `PHOTO`, `VIDEO_FILE` |
| 작업 상태 `status` | `QUEUED`, `RUNNING`, `DONE`, `FAILED` |
| 후보 상태 `status` | `SHOWN`, `SAVED`, `DISMISSED` |
| 못 찾은 이유 `reason` | `NOT_FOUND`, `NAME_MISMATCH`, `CLOSED` |

### 0.6 장소 정보 규칙 (04 G-01, G-08)

- 서버가 저장하는 것은 `placeId`, `label`, `category`, `day`, `order`, `memo`, 담은 사람이다.
- 검색 결과(API-10, API-24)와 후보(API-21)의 `name`, `address`는 서버가 구글에서 방금 받아 그대로 전달하는 값이고 저장하지 않는다.
- 담긴 장소 목록(API-12)에는 `name`, `address`가 없다. 💡 화면이 지도 SDK로 `placeId`의 이름과 주소를 받아 보여 주고, 받지 못하면 `label`을 보여 준다.
- `lat`, `lng`는 서버가 임시로 가진 값이다. 30일이 지나면 지우고 다시 받는다. 값이 없으면 `null`이 온다.

## 1. API 목록

| 번호 | 메서드와 주소 | 하는 일 | 권한 | 기능 | 상세 |
|---|---|---|---|---|---|
| API-01 | `POST /auth/signup` | 가입 | 없음 | C1 | 08-01 |
| API-02 | `POST /auth/login` | 로그인 | 없음 | C1 | 08-01 |
| API-03 | `GET /me` | 내 정보 | 계정 | C1 | 08-01 |
| API-04 | `POST /rooms` | 방 만들기 | 계정 | C2 | 08-01 |
| API-05 | `GET /rooms` | 내 방 목록 | 계정 | C1, C2 | 08-01 |
| API-06 | `GET /rooms/{roomId}` | 방 정보와 참여자 | 참여자 | C2, B1 | 08-01 |
| API-07 | `GET /invites/{inviteCode}` | 초대 링크 미리 보기 | 없음 | C3 | 08-01 |
| API-08 | `POST /invites/{inviteCode}/join` | 닉네임으로 참여 | 없음 | C3 | 08-01 |
| API-10 | `GET /rooms/{roomId}/places/search` | 장소 검색 | 참여자 | B2 | 08-02 |
| API-11 | `POST /rooms/{roomId}/places` | 장소 담기 | 참여자 | B2, A4 | 08-02 |
| API-12 | `GET /rooms/{roomId}/places` | 담긴 장소 목록 | 참여자 | B1, B6 | 08-02 |
| API-13 | `PATCH /rooms/{roomId}/places/{id}` | 분류와 메모 고치기 | 참여자 | B3 | 08-02 |
| API-14 | `PUT /rooms/{roomId}/places/{id}/position` | 날짜와 순서 옮기기 | 참여자 | B4, B5 | 08-02 |
| API-15 | `DELETE /rooms/{roomId}/places/{id}` | 장소 지우기 | 참여자 | B6 | 08-02 |
| API-20 | `POST /rooms/{roomId}/media-jobs` | 영상이나 사진 분석 요청 | 참여자 | A1, A2, A3 | 08-03 |
| API-21 | `GET /rooms/{roomId}/media-jobs/{jobId}` | 분석 상태와 후보 | 참여자 | A1, A2, A3 | 08-03 |
| API-22 | `GET /rooms/{roomId}/media-jobs` | 분석 작업 목록 | 참여자 | A1 | 08-03 |
| API-23 | `POST /rooms/{roomId}/candidates/{candidateId}/dismiss` | 후보 넘기기 | 참여자 | A4 | 08-03 |
| API-24 | `GET /rooms/{roomId}/places/{id}/related` | 관련 장소 | 참여자 | A5 | 08-03 |

API-09, API-16~19는 비워 둔 번호다. 새 API는 영역의 다음 번호를 쓴다.

## 2. 정해야 할 것

- ❓ 화면이 장소 이름을 받는 방식(0.6의 💡)과 그 호출 비용
- ❓ 방 이름과 날짜를 고치는 API, 방을 지우는 API, 참여자를 내보내는 API. 이번 범위에 넣을지 정해지지 않았다
- ❓ 토큰의 유효 기간
- ❓ 서버가 API 문서를 코드에서 자동으로 만들게 할지(springdoc-openapi). 쓰게 되면 `08_api/`의 요청과 응답 표는 자동 문서로 옮기고 이 파일에는 공통 규칙만 남긴다
