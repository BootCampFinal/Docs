# 07 DB 설계서

> 테이블, 칸, 제약. 테이블 이름의 원본이다.

상태: 1차본 (2026-12-22, 팀 확인 전)
표기: 💡 = 제안값, ❓ = 정해지지 않음

💡 DB는 PostgreSQL을 쓴다. 💡 구조 변경은 마이그레이션 파일(Flyway)로만 한다. `develop`에 합쳐진 마이그레이션 파일은 고치지 않고 새 번호의 파일을 더한다.

## 1. 테이블 사이의 관계

```
app_user 1 ── n room            (방장)
room     1 ── n room_member     (방장도 한 줄을 가진다)
room     1 ── n place
room     1 ── n media_job
media_analysis 1 ── n media_job (같은 영상의 결과를 여러 방이 다시 쓴다)
media_job 1 ── n candidate
candidate 0..1 ── 0..1 place    (후보를 담으면 연결된다)
```

## 2. 테이블

모든 테이블에 `id`(숫자, 자동 증가)와 `created_at`이 있다. 아래 표에는 적지 않는다.

### app_user (가입자)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `email` | 문자 255 | 겹치지 않음 | |
| `password_hash` | 문자 | | 해시로만 저장 |
| `nickname` | 문자 10 | | |
| `age_confirmed_at` | 시각 | | 만 18세 이상 확인란에 표시한 시각 |

### room (여행 방)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `owner_user_id` | 숫자 | `app_user` 참조 | 방장 |
| `name` | 문자 30 | | |
| `region` | 문자 2 | `KR`, `JP` | |
| `start_date`, `end_date` | 날짜 | 종료일 ≥ 시작일 | |
| `invite_code` | 문자 12 | 겹치지 않음 | 초대 링크에 쓰는 값 |
| `revision` | 숫자 | 기본 0 | 장소가 바뀔 때마다 1씩 오른다(04 B6) |

### room_member (참여자)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `room_id` | 숫자 | `room` 참조 | |
| `user_id` | 숫자 | `app_user` 참조, 비어 있을 수 있음 | 방장만 채워진다 |
| `nickname` | 문자 10 | 방 안에서 겹치지 않음 | |
| `role` | 문자 | `OWNER`, `GUEST` | |

### place (담긴 장소)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `room_id` | 숫자 | `room` 참조 | |
| `provider` | 문자 | 지금은 `GOOGLE`뿐 | 지도 제공자를 바꿀 때를 대비한 칸 |
| `provider_place_id` | 문자 255 | 방 안에서 `provider`와 함께 겹치지 않음 | 구글 장소 ID |
| `label` | 문자 50 | | 우리 쪽에서 만든 표시 이름(04 G-08) |
| `category` | 문자 | `ATTRACTION`, `LODGING`, `FOOD` | |
| `source` | 문자 | `SEARCH`, `YOUTUBE`, `PHOTO`, `FILE`, `RELATED` | |
| `candidate_id` | 숫자 | `candidate` 참조, 비어 있을 수 있음 | 후보에서 담았을 때 |
| `added_by_member_id` | 숫자 | `room_member` 참조 | |
| `day` | 날짜 | 비어 있을 수 있음 | 비어 있으면 모아 둔 곳 |
| `sort_order` | 숫자 | | 같은 `day` 안의 순서 |
| `memo` | 문자 200 | | |
| `lat`, `lng` | 소수 | 비어 있을 수 있음 | 임시 좌표 |
| `coord_cached_at` | 시각 | 비어 있을 수 있음 | 좌표를 받은 시각. 30일이 지나면 좌표를 지운다 |
| `updated_at` | 시각 | | |

가게 이름, 주소, 영업시간을 담는 칸은 만들지 않는다(05 P-01).

### media_analysis (분석 결과 저장)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `kind` | 문자 | `YOUTUBE`, `PHOTO`, `VIDEO_FILE` | |
| `source_key` | 문자 64 | `kind`와 함께 겹치지 않음 | 유튜브 영상 ID나 파일 내용의 해시 |
| `media_date` | 날짜 | 비어 있을 수 있음 | 영상이 올라온 날짜, 사진을 찍은 날짜 |
| `extracted` | JSON | | AI가 뽑은 이름과 지역 단서 목록 |
| `analyzed_at` | 시각 | | |

같은 영상을 다시 넣으면 이 테이블의 결과를 쓰고 Gemini를 부르지 않는다(04 A1).

### media_job (분석 작업)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `room_id` | 숫자 | `room` 참조 | |
| `requested_by_member_id` | 숫자 | `room_member` 참조 | |
| `kind` | 문자 | | |
| `analysis_id` | 숫자 | `media_analysis` 참조, 비어 있을 수 있음 | 분석이 끝나면 채워진다 |
| `status` | 문자 | `QUEUED`, `RUNNING`, `DONE`, `FAILED` | |
| `fail_reason` | 문자 | 비어 있을 수 있음 | |
| `finished_at` | 시각 | 비어 있을 수 있음 | |

### candidate (후보)

| 칸 | 형식 | 제약 | 뜻 |
|---|---|---|---|
| `job_id` | 숫자 | `media_job` 참조 | |
| `room_id` | 숫자 | `room` 참조 | |
| `extracted_name` | 문자 100 | | AI가 뽑은 이름 |
| `match_result` | 문자 | `MATCHED`, `NOT_FOUND`, `NAME_MISMATCH`, `CLOSED` | 장소 검색으로 확인한 결과 |
| `provider_place_id` | 문자 255 | `MATCHED`일 때만 | |
| `category` | 문자 | `MATCHED`일 때만 | |
| `status` | 문자 | `SHOWN`, `SAVED`, `DISMISSED` | |

`MATCHED`가 아닌 줄은 API-21의 `unmatched`로 나간다.

## 3. 정해야 할 것

- ❓ 후보의 이름과 주소를 조회할 때마다 구글에서 다시 받으면 호출이 많아진다. 화면이 받도록 바꿀지 정한다(08 0.6)
- ❓ 방을 지울 때 딸린 자료를 함께 지울지
- ❓ 올린 파일을 어디에 두고 언제 지우는지(05 P-05)
