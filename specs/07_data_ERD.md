# 07 데이터 · ERD

> 이 문서는 무엇의 원본인가: **테이블·컬럼·제약, 격리 규칙(I-xx), 마이그레이션 계획, 시드표와 기대값**
> 누가 쓰나: DB관리 (도메인관리 검토)
> 언제 확정하나: M1 설계 확정(`v0.1-m1-design`). 이후 바꾸려면 `결정` 이슈 → 변경 메모 → 이 문서 + 13 한 줄 → **새** 마이그레이션 버전 파일

상태: 초안 (2026-12-27 유튜브·사진 장소 찾기 M1 제외와 문서 검토 결과, 2026-12-28 결정 반영)

> 원본(12월 27일 초안)의 사본이다. 장소 검색(우리 DB), 변경 기록, WebSocket 신호 결정을 반영했다. M1 범위는 [M1](../milestones/M1.md)을 따른다.

DB: MySQL 8.0 · InnoDB · utf8mb4 💡 (D-20), 마이그레이션 도구: Flyway 💡 (D-20). 💡 = 제안값. 「M1 제외」인 것은 마일스톤 1에서 만들지 않는다. 테이블 구조는 팀 확정 사항을 지키려고 제안한 것이다 💡.

---

## 1. 원칙

- 차례가 오지 않은 단계의 테이블·컬럼은 미리 만들지 않는다(4장에 적어만 둔다).
- PK는 `BIGINT AUTO_INCREMENT`. 이메일 같은 업무 값을 키로 쓰지 않는다. 연결만 하는 표는 두 컬럼을 묶어 PK로 쓴다.
- enum은 `VARCHAR` + 이름 붙인 `CHECK`. 값 이름은 08 0.4와 글자까지 같다.
- 시각은 서버가 UTC로 넣는다(시계 주입). DB 기본값은 빠뜨렸을 때를 위한 것이다.
- **회의실의 내용을 바꾸는 트랜잭션은 `rooms`의 그 줄을 `SELECT ... FOR UPDATE`로 먼저 잠그고, 끝날 때 `version`을 1 올린다.** 한 회의실의 변경이 차례대로 처리되어 8명 제한과 순서가 깨지지 않는다. `version`은 바뀐 것을 알아차리는 데만 쓰고 저장을 막지 않는다 (D-14). 그래서 JPA의 `@Version`은 쓰지 않는다.
- **여러 회의실을 한 트랜잭션에서 잠글 때는 `rooms.id`가 작은 것부터 잠근다.** 닉네임 바꾸기(API-06)가 그렇다. 순서가 다르면 서로 기다리다 한쪽이 실패한다 (T-69).
- **트랜잭션 격리 수준은 `READ COMMITTED`로 한다.** MySQL 기본값(`REPEATABLE READ`)은 처음 조회한 순간의 데이터를 계속 보여 준다. 그래서 초대 코드로 회의실을 찾은 뒤 잠그면, 기다리는 동안 늘어난 인원을 못 보고 8명을 넘긴다 (T-22). 잠금과 격리 수준이 둘 다 필요하다.
- **API-11의 조회만 `REPEATABLE READ` 읽기 전용 트랜잭션 하나로 한다.** `version`과 후보지, 일정을 나누어 읽어도 같은 순간의 값이 되게 하려는 것이다.
- **후보지, 폴더, 일정 항목, 숙소의 삭제는 숨기기다.** `deletions`에 한 줄을 적고 그 번호를 `deletion_id`에 넣는다. 조회는 `deletion_id`가 빈 것만 고른다. 되돌리면 같은 번호를 가진 것을 모두 비운다.
- **진짜로 지우는 것은 회의실과 직접 만든 태그뿐이다.** 회의실을 지울 때는 **같은 트랜잭션에서 여행 계획의 여섯 테이블을 먼저 지우고 `rooms`를 지운다** (T-59). 여행 계획은 `places`, `folders`, `tags`, `deletions` 순서로 지운다. `plan_items`와 `deletion_moved_places`는 `places`를 지울 때 함께 지워진다. 태그를 후보지보다 먼저 지우면 FK에 막힌다. `room_members`, `invites`, `edit_requests`는 `rooms`의 FK가 `CASCADE`로 지운다.
- **컨텍스트 사이에는 FK를 걸지 않고 번호만 저장한다** ([0003](../decisions/0003-Backend-구조.md)). 표에는 「FK 없음」이라고 적었다. 같은 컨텍스트 안의 FK는 그대로 건다. 번호가 있는지는 저장하기 전에 서버가 확인한다: 이용자는 로그인 세션, 회의실은 권한 확인, 공공 장소는 담을 때의 조회.
- **날짜가 아니라 몇 일차인지를 저장한다.** 시작일을 옮겨도 일정 항목은 고치지 않는다 (T-15).
- **장소 검색은 `public_places`에서만 한다.** 카카오 장소 검색은 쓰지 않는다. 카카오가 준 이름·주소·좌표는 어느 테이블에도 넣지 않는다 (D-16). 카카오맵은 저장한 좌표를 보여 주는 데만 쓴다.
- 계산할 수 있는 것은 저장하지 않는다: 일차 배지, 핀 색, 숙소 겹침, 여행 일수. 지금 참석 중인 사람과 WebSocket 연결은 서버 메모리에만 둔다.
- 로그인 세션은 Spring Session이 제공하는 테이블을 쓴다 💡. 아래 표에는 넣지 않았다.

## 2. ERD

```mermaid
erDiagram
  users ||--o{ social_accounts : "소셜 연결"
  users ||..o{ room_members : "참여함"
  rooms ||--o{ room_members : "일행"
  rooms ||--o{ invites : "초대 링크"
  rooms ||--o{ edit_requests : "권한 요청"
  room_members ||--o{ edit_requests : "요청함"
  rooms ||..o{ folders : ""
  rooms ||..o{ tags : ""
  folders ||--o{ places : "담음"
  tags ||--o{ places : "달림"
  public_places |o..o{ places : "가져옴"
  places ||--o{ plan_items : "날짜에 담음"
  rooms ||..o{ deletions : "삭제 기록"
  deletions |o--o{ places : "숨김"
  deletions |o--o{ plan_items : "숨김"
  deletions |o--o{ folders : "숨김"
  deletions ||--o{ deletion_moved_places : "옮긴 후보지"
```

실선은 FK가 있고, 점선은 컨텍스트가 달라 번호만 저장한다.

`places`, `plan_items`에도 `room_id`가 있다. 회의실 하나를 한 번에 읽고 격리를 확인하기 쉽게 하려는 것이다.

## 3. 테이블 (V1)

### 3.1 `users` — 이용자

근거: F-AUTH-01, F-AUTH-03. 이메일 가입자와 소셜 로그인 이용자를 함께 담는다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| email | VARCHAR(255) | NULL 가능 | 로그인 이메일. 소셜 로그인만 쓰면 없을 수 있다. 겹칠 수 없다 |
| password_hash | VARCHAR(100) | NULL 가능 | 암호화한 비밀번호. 소셜 로그인만 쓰면 없다 |
| nickname | VARCHAR(10) | NOT NULL | 닉네임. 모든 회의실에서 같이 쓴다. 소셜 이름은 앞 10자만 넣고, 없거나 2자가 안 되면 임시 닉네임을 넣는다 (T-57) |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |

- UNIQUE: (email)
- `email`과 `password_hash`가 둘 다 비어 있는데 소셜 계정도 없는 이용자는 만들지 않는다 (서버).

### 3.2 `social_accounts` — 카카오, 구글 계정 연결

근거: F-AUTH-02.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| user_id | BIGINT | NOT NULL, FK → users.id (함께 삭제) | 이용자 |
| provider | VARCHAR(10) | NOT NULL, CHECK `ck_social_provider` IN (KAKAO, GOOGLE) | KAKAO, GOOGLE |
| provider_user_id | VARCHAR(100) | NOT NULL | 그 서비스가 준 회원 번호. 서비스와 묶어 겹칠 수 없다 |

- UNIQUE: (provider, provider_user_id)

### 3.3 `rooms` — 회의실

근거: F-ROOM-01, F-ROOM-03, F-INVITE-03, F-SYNC-01.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| name | VARCHAR(30) | NOT NULL | 이름. 필수 |
| description | VARCHAR(200) | NULL 가능 | 설명 |
| country | CHAR(2) | NOT NULL, 기본 KR | 여행지 나라. P0는 모두 KR, 일본을 더할 때 JP를 쓴다 |
| start_date | DATE | NULL 가능 | 여행 시작일. 종료일과 함께 있거나 함께 없다 |
| end_date | DATE | NULL 가능 | 여행 종료일. 시작일부터 30일까지 |
| departure | VARCHAR(10) | NULL 가능 | 출발지 이름. 티켓에 보인다 💡 |
| destination | VARCHAR(10) | NULL 가능 | 도착지 이름. 티켓에 보인다 💡 |
| transport | VARCHAR(10) | NULL 가능, CHECK `ck_rooms_transport` IN (PLANE, TRAIN, BUS, CAR, SHIP) | 타고 가는 것. 티켓의 그림과 색을 정한다 💡 |
| link_role | VARCHAR(10) | NOT NULL, CHECK `ck_rooms_link_role` IN (EDITOR, VIEWER), 기본 VIEWER | 링크로 들어온 사람의 권한. EDITOR, VIEWER |
| version | BIGINT | NOT NULL, 기본 1 | 바뀔 때마다 1씩 오르는 번호. WebSocket 신호와 API-11에서 바뀐 것을 알아차리는 데 쓴다 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| updated_at | DATETIME(3) | NOT NULL | 마지막으로 바뀐 때 (UTC) |

- 그 밖의 CHECK: `ck_rooms_period`
- 기간은 DB의 CHECK로도 막는다. 시작일과 종료일은 함께 있거나 함께 없고, 시작일을 포함해 30일까지다 (T-10~T-13).
- 기간을 둘 다 비우면 날짜에 있던 일정 항목의 `day_number`를 모두 비운다 (T-58).
- 이름과 설명의 길이, 앞뒤 빈칸은 서버에서 확인한다.

### 3.4 `room_members` — 방장과 일행

근거: F-INVITE-04, F-MEMBER-01~F-MEMBER-04. 나간 사람도 지우지 않는다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| user_id | BIGINT | NOT NULL, users.id의 번호 (FK 없음) | 이용자. 회의실마다 한 줄만 |
| role | VARCHAR(10) | NOT NULL, CHECK `ck_member_role` IN (OWNER, EDITOR, VIEWER) | OWNER, EDITOR, VIEWER |
| status | VARCHAR(10) | NOT NULL, CHECK `ck_member_status` IN (ACTIVE, LEFT, REMOVED), 기본 ACTIVE | ACTIVE(참여 중), LEFT(스스로 나감), REMOVED(내보냄) |
| joined_at | DATETIME(3) | NOT NULL | 들어온 때 |
| ended_at | DATETIME(3) | NULL 가능 | 나가거나 내보낸 때 |

- UNIQUE: (room_id, user_id)
- 인덱스: (user_id, status)
- 참여 중인 사람 8명 제한은 서버에서 확인한다. `rooms`의 그 줄을 잠근 뒤 센다 (T-21, T-22).
- 방장은 회의실마다 한 명이다 (서버).

### 3.5 `invites` — 초대 링크

근거: F-INVITE-01, F-INVITE-02, F-INVITE-04. 새로 만들 때마다 한 줄씩 쌓인다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| code | VARCHAR(32) | NOT NULL, COLLATE utf8mb4_bin | 링크에 넣는 무작위 글자. 겹칠 수 없고 대소문자를 구분한다 |
| expires_at | DATETIME(3) | NOT NULL | 만료 시각. 만든 때부터 7일 |
| revoked_at | DATETIME(3) | NULL 가능 | 새 링크로 바뀌어 막힌 때 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |

- UNIQUE: (code)
- 인덱스: (room_id, id)
- 지금 쓰는 링크는 가장 최근 줄이고, `revoked_at`이 비어 있고 `expires_at` 전이어야 한다 (서버).

### 3.6 `edit_requests` — 뷰어의 편집 권한 요청

근거: F-MEMBER-02.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| member_id | BIGINT | NOT NULL, FK → room_members.id (함께 삭제) | 요청한 일행 |
| status | VARCHAR(10) | NOT NULL, CHECK `ck_request_status` IN (PENDING, APPROVED, REJECTED, CANCELED), 기본 PENDING | PENDING, APPROVED, REJECTED, CANCELED(요청한 사람이 나가거나 내보내짐) |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| decided_at | DATETIME(3) | NULL 가능 | 방장이 답했거나 취소된 때 |

- 인덱스: (room_id, status)
- 한 사람의 `PENDING`은 하나만 있다 (서버, T-25).
- 방장이 직접 편집자로 바꾸면 `PENDING`을 `APPROVED`로, 나가거나 내보내지면 `CANCELED`로 끝내고 `decided_at`을 적는다 (T-61, T-62).

### 3.7 `folders` — 후보지를 담는 폴더

근거: F-FOLDER-01~F-FOLDER-03.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, rooms.id의 번호 (FK 없음) | 회의실 |
| name | VARCHAR(30) | NOT NULL | 이름 |
| is_default | BOOLEAN | NOT NULL, 기본 0 | 기본 폴더인지. 회의실마다 하나 |
| deletion_id | BIGINT | NULL 가능, FK → deletions.id (함께 삭제) | 지워졌으면 삭제 기록 번호, 아니면 비어 있음 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| updated_at | DATETIME(3) | NOT NULL | 마지막으로 바뀐 때 (UTC) |

- 인덱스: (room_id, deletion_id)
- 기본 폴더는 회의실마다 하나이고 지울 수 없다 (서버, T-36).

### 3.8 `tags` — 태그

근거: F-PLACE-04. 회의실을 만들 때 다섯 개를 넣는다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, rooms.id의 번호 (FK 없음) | 회의실 |
| name | VARCHAR(10) | NOT NULL | 이름. 회의실 안에서 겹칠 수 없다 |
| code | VARCHAR(10) | NOT NULL, CHECK `ck_tag_code` IN (SIGHT, FOOD, CAFE, SHOP, ETC, CUSTOM) | 핀 모양. SIGHT, FOOD, CAFE, SHOP, ETC, CUSTOM(직접 만든 것) |

- UNIQUE: (room_id, name)
- `CUSTOM`이 아닌 태그는 지울 수 없다 (서버, T-33). 지울 때는 후보지를 먼저 기타로 바꾼다 (T-32). `deletion_id`가 있는 숨긴 후보지도 빠짐없이 바꾼다. 빠뜨리면 FK에 막힌다 (T-63).

### 3.9 `public_places` — 소상공인 상가정보와 TourAPI를 미리 받아 둔 목록

근거: F-PLACE-01. 회의실과 상관없이 하나만 둔다. 장소 검색은 이 테이블에서 한다. 자료는 제주부터 넣는다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| source | VARCHAR(10) | NOT NULL, CHECK `ck_public_source` IN (STORE, TOUR) | STORE(소상공인 상가정보), TOUR(TourAPI) |
| source_key | VARCHAR(60) | NOT NULL | 원래 자료의 번호. STORE는 상가업소번호, TOUR는 콘텐츠 번호. 자료와 묶어 겹칠 수 없다 |
| name | VARCHAR(200) | NOT NULL | 이름 |
| search_name | VARCHAR(200) | NOT NULL | 띄어쓰기와 기호를 뺀 이름. 검색할 때 쓴다 |
| address | VARCHAR(255) | NULL 가능 | 주소 |
| latitude | DECIMAL(10,7) | NOT NULL | 위도 |
| longitude | DECIMAL(10,7) | NOT NULL | 경도 |
| tag_code | VARCHAR(10) | NOT NULL, 기본 ETC | 자동으로 달 태그 |
| is_open | BOOLEAN | NOT NULL, 기본 1 | 영업 중인지. 같은 지역의 자료를 새로 받았을 때 없어졌으면 false 💡. 검색에서 뺀다 |
| synced_at | DATETIME(3) | NOT NULL | 자료를 받은 때 |

- UNIQUE: (source, source_key)
- 인덱스: (search_name)
- 이름의 중간을 찾는 검색은 이 인덱스를 쓰지 못한다. 전국 자료를 넣기 전에 속도를 재고, 느리면 전문 검색 인덱스를 검토한다 💡.
- 상가정보는 음식점, 카페, 숙박, 쇼핑 등 여행에 쓰는 업종만 넣는다.
- 화면이 고칠 수 없다. 자료를 받는 작업만 넣고 고친다. 같은 번호가 다시 오면 덮어쓴다.

### 3.10 `places` — 후보지

근거: F-PLACE-01~F-PLACE-05. 날짜에 담아도 여기 남는다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, rooms.id의 번호 (FK 없음) | 회의실 |
| folder_id | BIGINT | NOT NULL, FK → folders.id (함께 삭제) | 폴더. 한 곳에만 있다 |
| tag_id | BIGINT | NOT NULL, FK → tags.id (삭제 막음) | 태그. 하나만 |
| name | VARCHAR(200) | NOT NULL | 이름. 사람이 적는 것은 100자까지(서버), 공공 자료의 이름은 200자까지 (T-66) |
| address | VARCHAR(255) | NULL 가능 | 주소 |
| latitude | DECIMAL(10,7) | NOT NULL | 위도. 위치 없는 후보지는 없다 (T-81) |
| longitude | DECIMAL(10,7) | NOT NULL | 경도 |
| description | VARCHAR(500) | NULL 가능 | 설명 |
| source | VARCHAR(10) | NOT NULL, CHECK `ck_place_source` IN (PUBLIC, PIN) | PUBLIC(공공 자료), PIN(직접 찍음) |
| public_place_id | BIGINT | NULL 가능, public_places.id의 번호 (FK 없음) | 가져온 공공 자료 |
| created_by | BIGINT | NOT NULL, users.id의 번호 (FK 없음) | 담은 사람 |
| deletion_id | BIGINT | NULL 가능, FK → deletions.id (함께 삭제) | 지워졌으면 삭제 기록 번호 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| updated_at | DATETIME(3) | NOT NULL | 마지막으로 바뀐 때 (UTC) |

- 인덱스: (room_id, deletion_id)
- 같은 `public_place_id`를 한 회의실에 두 번 담는 것은 서버에서 막는다. 지운 것은 세지 않으므로 DB 유일 제약으로 막지 않는다 (T-29).
- 폴더와 태그가 같은 회의실의 것인지는 서버에서 확인한다 (X-09).

### 3.11 `plan_items` — 일정 항목

근거: F-PLAN-01~F-PLAN-05. 같은 후보지를 여러 번 담으면 여러 줄이 된다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, rooms.id의 번호 (FK 없음) | 회의실 |
| place_id | BIGINT | NOT NULL, FK → places.id (함께 삭제) | 후보지 |
| day_number | INT | NULL 가능 | 몇 일차인지. 비어 있으면 날짜 미정 칸 |
| position | INT | NOT NULL | 그날 안의 순서. 0부터 |
| start_time | TIME | NULL 가능 | 시작 시각 |
| memo | VARCHAR(500) | NULL 가능 | 메모 |
| created_by | BIGINT | NOT NULL, users.id의 번호 (FK 없음) | 담은 사람 |
| deletion_id | BIGINT | NULL 가능, FK → deletions.id (함께 삭제) | 지워졌으면 삭제 기록 번호 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| updated_at | DATETIME(3) | NOT NULL | 마지막으로 바뀐 때 (UTC) |

- 인덱스: (room_id, deletion_id, day_number, position)
- 그 밖의 CHECK: `ck_item_day`
- `day_number`가 여행 일수를 넘지 않는지는 서버에서 확인한다 (T-38). DB는 1~30만 막는다.
- `position`이 겹치지 않는 것은 그날 전체를 다시 매겨서 지킨다 (T-40). 앞에 놓을 항목이 그날에 없으면 맨 끝에 놓는다 (T-39, T-67).

### 3.12 `deletions` — 삭제 기록

근거: F-PLACE-05, F-PLAN-04, F-SYNC-04. 되돌리기에 쓴다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, rooms.id의 번호 (FK 없음) | 회의실 |
| user_id | BIGINT | NOT NULL, users.id의 번호 (FK 없음) | 지운 사람. 본인만 되돌린다 |
| target_type | VARCHAR(10) | NOT NULL, CHECK `ck_deletion_type` IN (PLACE, FOLDER, PLAN_ITEM, STAY) | PLACE, FOLDER, PLAN_ITEM, STAY |
| target_id | BIGINT | NOT NULL | 지운 것의 번호 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| undone_at | DATETIME(3) | NULL 가능 | 되돌린 때 |

- 인덱스: (room_id, user_id, id)
- `deletion_id`가 비어 있지 않은 것은 어느 조회에도 나오지 않는다. 태그를 지울 때 기타로 바꾸는 작업만 예외로 숨긴 것까지 다룬다.
- 되돌리기 전에 확인한다. 일정 항목의 후보지가 숨겨져 있거나, 같은 `public_place_id`의 후보지가 다시 담겨 있으면 되돌리지 않는다 (서버, T-64, T-65).
- 지우지 않은 폴더끼리는 이름이 겹칠 수 없다. 지운 폴더의 행이 남으므로 DB 제약이 아니라 회의실을 잠근 뒤 서버가 확인한다.
- 되돌릴 때 같은 이름의 폴더가 있으면 지운 폴더의 행은 그대로 숨겨 두고, 그 폴더에 있던 후보지(따로 지운 것 포함)의 `folder_id`를 같은 이름의 폴더로 바꾼다. 윈도우 파일 탐색기의 폴더 합치기에서 따온 동작이다.
- 폴더를 지우면 폴더, 든 후보지, 그 일정 항목에 같은 `deletion_id`를 넣는다. 이미 지운 후보지와 이미 뺀 일정 항목은 원래 삭제 기록을 그대로 둔다. 폴더를 되돌릴 때 같은 `public_place_id`가 다시 담긴 후보지와 그 일정 항목은 비우지 않고 나머지만 되돌린다 (서버, T-89, T-90).

### 3.13 `deletion_moved_places` — 폴더를 지울 때 기본 폴더로 옮긴 후보지

근거: F-FOLDER-03, F-SYNC-04. 되돌리면 원래 폴더로 보낸다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| deletion_id | BIGINT | PK, NOT NULL, FK → deletions.id (함께 삭제) | 삭제 기록 |
| place_id | BIGINT | PK, NOT NULL, FK → places.id (함께 삭제) | 옮긴 후보지 |

- 폴더를 지우면 든 후보지도 함께 숨기므로 지금은 새로 쓰지 않는다. 테이블은 남겨 둔다.

## 4. 나중에 추가할 것 (지금 만들지 않음)

| 단계 (마이그레이션) | 추가 | 내용 |
|---|---|---|
| P0-나머지 (V2) | `change_logs` | 변경 기록 (F-SYNC-05) |
| P0-나머지 (V3) | `stays` | 숙소 (F-STAY-01~F-STAY-03) |
| P0-나머지 (V4) | `field_edits`, `processed_requests` | 끊겼을 때 저장 (F-SYNC-03) |
| M1 제외 (번호 없음) | `videos`, `video_candidates`, `places.video_candidate_id` | 유튜브 (F-VIDEO-01~F-VIDEO-03). M1에서 만들지 않는다 |

모두 더하기만 하고 V1의 컬럼을 고치거나 지우지 않는다. 설계는 아래에 적어 둔다. 4.1~4.5의 `rooms`, `users`, `public_places`를 가리키는 FK는 그 기능을 어느 컨텍스트에 둘지 정할 때 1장의 원칙에 맞춘다.

### 4.1 `videos` — 등록한 유튜브 영상 (M1 제외)

> **4.1과 4.2는 마일스톤 1에서 만들지 않는다.** 나중에 다시 검토할 때를 위한 기록이다. 마이그레이션 번호도 그때 정한다.

근거: F-VIDEO-01, F-VIDEO-02.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| youtube_id | VARCHAR(20) | NOT NULL | 영상 번호. 회의실 안에서 겹칠 수 없다 |
| title | VARCHAR(200) | NULL 가능 | 제목 |
| status | VARCHAR(10) | NOT NULL, CHECK `ck_video_status` IN (WAITING, RUNNING, DONE, FAILED), 기본 WAITING | WAITING, RUNNING, DONE, FAILED |
| attempts | INT | NOT NULL, 기본 0 | 시도한 횟수. 2번까지 |
| fail_code | VARCHAR(40) | NULL 가능 | 실패한 이유 |
| created_by | BIGINT | NOT NULL, FK → users.id (삭제 막음) | 등록한 사람 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| finished_at | DATETIME(3) | NULL 가능 | 끝난 때 |

- UNIQUE: (room_id, youtube_id)
- 하루 10개는 `created_at`을 한국 날짜로 세어 서버에서 확인한다 (T-52).

### 4.2 `video_candidates` — 영상에서 찾은 곳 (M1 제외)

근거: F-VIDEO-03. 고르기 전이라 후보지와 따로 둔다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| video_id | BIGINT | NOT NULL, FK → videos.id (함께 삭제) | 영상 |
| name | VARCHAR(100) | NOT NULL | 찾은 이름 |
| evidence | VARCHAR(300) | NULL 가능 | 영상에서 찾은 근거 |
| seconds | INT | NULL 가능 | 영상의 몇 초인지 |
| public_place_id | BIGINT | NULL 가능, FK → public_places.id (비움) | 맞춘 공공 자료. 못 찾으면 비움 |

- 이 기능을 만들 때 `places`에 `video_candidate_id`(BIGINT, NULL 가능, FK → video_candidates.id, 비움)를 더한다. 영상에서 찾았으면 그 결과를 가리킨다.

### 4.3 `stays` — 숙소 (V3)

근거: F-STAY-01~F-STAY-03. 후보지와 따로 둔다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| name | VARCHAR(200) | NOT NULL | 이름. 사람이 적는 것은 100자까지(서버), 공공 자료의 이름은 200자까지 |
| address | VARCHAR(255) | NULL 가능 | 주소 |
| latitude | DECIMAL(10,7) | NOT NULL | 위도 |
| longitude | DECIMAL(10,7) | NOT NULL | 경도 |
| check_in | DATE | NOT NULL | 체크인 날짜 |
| check_out | DATE | NOT NULL | 체크아웃 날짜. 체크인보다 뒤 |
| source | VARCHAR(10) | NOT NULL, CHECK `ck_stay_source` IN (PUBLIC, PIN) | PUBLIC, PIN |
| public_place_id | BIGINT | NULL 가능, FK → public_places.id (비움) | 가져온 공공 자료 |
| created_by | BIGINT | NOT NULL, FK → users.id (삭제 막음) | 등록한 사람 |
| deletion_id | BIGINT | NULL 가능, FK → deletions.id (함께 삭제) | 지워졌으면 삭제 기록 번호 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |
| updated_at | DATETIME(3) | NOT NULL | 마지막으로 바뀐 때 (UTC) |

- 인덱스: (room_id, deletion_id, check_in)
- 그 밖의 CHECK: `ck_stay_dates`
- 날짜가 겹치는 숙소는 막지 않고 알린다 (T-55, T-56).
- 등록하거나 날짜를 고칠 때 여행 기간 안인지는 서버에서 확인한다 (T-82, T-83). 나중에 여행 기간이 바뀌어도 숙소 줄은 고치거나 지우지 않는다 (T-84). 기간 밖인지는 계산할 수 있으므로 저장하지 않는다.

### 4.4 `field_edits` — 칸마다 마지막으로 고친 때 (V4)

근거: F-SYNC-03. 끊겼다가 늦게 도착한 수정을 가려낸다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| target_type | VARCHAR(10) | PK, NOT NULL | ROOM, FOLDER, PLACE, PLAN_ITEM, STAY |
| target_id | BIGINT | PK, NOT NULL | 고친 것의 번호 |
| field | VARCHAR(30) | PK, NOT NULL | 칸 이름. 순서·날짜 바꾸기는 `position` 하나로 적는다 |
| edited_at | DATETIME(3) | NOT NULL | 고친 때 |

- 고칠 때마다 같은 줄을 덮어쓴다. 남아 있는 시각보다 이른 수정은 건너뛴다 (T-46).

### 4.5 `processed_requests` — 이미 처리한 요청 (V4)

근거: F-SYNC-03. 다시 연결되면서 같은 추가가 두 번 되는 것을 막는다.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| user_id | BIGINT | PK, NOT NULL, FK → users.id (함께 삭제) | 보낸 사람 |
| request_id | CHAR(36) | PK, NOT NULL | 화면이 만든 무작위 번호 |
| room_id | BIGINT | NOT NULL, FK → rooms.id (함께 삭제) | 회의실 |
| result_id | BIGINT | NULL 가능 | 만들어진 것의 번호 |
| created_at | DATETIME(3) | NOT NULL | 만든 때 (UTC) |

- 하루가 지난 줄은 지워도 된다 💡.

### 4.6 `change_logs` — 변경 기록 (V2)

근거: F-SYNC-05. 누가 무엇을 바꿨는지 보여 주고, 덮인 값을 확인하는 데 쓴다. 구조는 제안이다 💡.

| 컬럼 | 타입 | 제약 | 설명 |
|---|---|---|---|
| id | BIGINT | PK |  |
| room_id | BIGINT | NOT NULL, rooms.id의 번호 (FK 없음) | 회의실 |
| user_id | BIGINT | NOT NULL, users.id의 번호 (FK 없음) | 바꾼 사람 |
| action | VARCHAR(10) | NOT NULL, CHECK `ck_change_action` IN (CREATE, UPDATE, MOVE, DELETE, UNDO) | CREATE(만듦), UPDATE(고침), MOVE(순서·날짜 바꿈), DELETE(지움), UNDO(되돌림) |
| target_type | VARCHAR(10) | NOT NULL, CHECK `ck_change_type` IN (ROOM, FOLDER, TAG, PLACE, PLAN_ITEM, STAY) | 바꾼 것의 종류 |
| target_id | BIGINT | NOT NULL | 바꾼 것의 번호. 지워져도 기록이 남도록 FK를 걸지 않는다 |
| target_name | VARCHAR(200) | NOT NULL | 바꾼 때의 이름. 일정 항목은 후보지 이름 |
| field | VARCHAR(30) | NULL 가능 | UPDATE일 때 고친 칸 이름. MOVE는 `dayNumber`, 나머지는 비움 |
| old_value | VARCHAR(500) | NULL 가능 | 전 값. 비어 있었으면 비움 |
| new_value | VARCHAR(500) | NULL 가능 | 새 값. 비웠으면 비움 |
| changed_at | DATETIME(3) | NOT NULL | 바꾼 때 (UTC). 합친 줄은 마지막에 바꾼 때 |

- 인덱스: (room_id, id), (room_id, target_type, target_id, id)
- 회의실을 지우면 변경 기록이 그 회의실의 줄을 같은 트랜잭션에서 지운다.
- 내용을 바꾸는 것과 **같은 트랜잭션**에서 적는다. 바꾸기가 실패하면 기록도 남지 않는다.
- 한 번에 여러 칸을 고치면 칸마다 한 줄이다. 위치는 `location` 한 칸으로 보고 `위도,경도`로 적는다.
- 폴더와 태그를 바꾸면 번호가 아니라 그때의 이름을 적는다. MOVE의 값은 일차이고, 비어 있으면 날짜 미정 칸이다. 같은 날에서 순서만 바꾸면 두 값이 같다.
- 같은 칸의 마지막 기록이 같은 사람의 1분 안 UPDATE이면 새 줄을 넣지 않고 `new_value`와 `changed_at`만 바꾼다 (T-73).
- 합친 줄의 `new_value`가 `old_value`와 같아지면 그 줄을 지운다. 내용은 그대로 저장한다.
- 값이 그대로인 UPDATE는 적지 않는다 (T-74).
- 태그를 지울 때 바뀐 후보지, 기간을 줄일 때 옮겨진 항목처럼 따라서 바뀐 것은 적지 않는다.

## 5. 격리 규칙 (I-xx)

격리의 기준은 **회의실**이다.

| ID | 규칙 | 지키는 곳 |
|---|---|---|
| I-01 | 회의실 데이터는 `room_members`에서 `ACTIVE`인 일행인지 확인한 뒤에만 읽고 쓴다 | `room` 도메인의 확인 메서드 한 곳, X-01, X-07 |
| I-02 | 폴더, 후보지, 일정 항목 등은 번호만으로 찾지 않고 늘 `room_id`와 함께 찾는다 | Repository `…AndRoomId`, X-08, X-09 |
| I-03 | 없거나, 지워졌거나, 일행이 아니면 똑같은 404 | X-01, X-08 |
| I-04 | 이용자 번호는 세션에서만 얻는다. 요청 값의 이용자 번호는 쓰지 않는다 | X-12 |
| I-05 | 권한(방장·편집자·뷰어)은 요청마다 그 회의실의 `role`로 확인한다 | X-03, X-04 |
| I-06 | `public_places`는 회의실과 상관없는 읽기 전용 자료다. 이용자가 바꾸는 API를 만들지 않는다 | 08 1장 |

## 6. 마이그레이션 계획

| 버전 | 단계 | 내용 |
|---|---|---|
| `V1__init.sql` | P0-핵심 | 3장의 13개 테이블, 제약, 인덱스 |
| `V2__add_change_log.sql` | P0-나머지 | 4장 V2 행 |
| `V3__add_stay.sql` | P0-나머지 | 4장 V3 행 |
| `V4__add_offline.sql` | P0-나머지 | 4장 V4 행 |

- **이미 머지된 버전 파일은 고치지 않는다.** 바꿀 것은 다음 버전 파일로 더한다.
- 번호는 `develop`에 머지되는 순서다. 만드는 순서가 바뀌면 아직 머지하지 않은 파일의 번호를 바꾼다.
- 마이그레이션은 Backend 레포의 `src/main/resources/db/migration/`에만 두고 DB관리가 작성·리뷰한다. DB를 바꾸는 PR은 한 번에 하나만 연다.
- 스키마·데이터를 마이그레이션 밖에서(손 SQL, `ddl-auto: update`) 바꾸지 않는다. JPA는 `validate`.
- 공공 자료(`public_places`)와 시연 데이터는 마이그레이션이 아니다. 공공 자료는 따로 받는 작업으로 넣는다.

## 7. 시드 구성 (시연·테스트)

| 항목 | 규칙 |
|---|---|
| 위치 | `db/seed/demo_seed.sql` (서버·마이그레이션이 읽지 않음) |
| 넣는 곳 | 시연 전용 DB만. 공공 자료를 먼저 받아 둔다 |
| 날짜 | 오늘(D) 기준 상대값 |
| 장소의 주소·좌표 | `public_places`에서 가져온다. 시드에 직접 적지 않는다 |

> ❓ 아래 시드는 부산 장소를 쓰는데 공공 자료는 제주부터 넣는다. 시드를 제주로 바꾸거나 부산 자료도 함께 받아야 한다 (08 10장 ❓3).

### 7.1 시드 데이터 💡

| 구분 | 값 |
|---|---|
| 이용자 | 영희, 철수, 민수, 지수 |
| 회의실 1 「부산 2박」 | D+14 ~ D+16. 방장 영희, 편집자 철수, 뷰어 민수 |
| 회의실 1의 폴더 | 기본, 맛집 |
| 회의실 1의 후보지 | 기본: 해운대해수욕장(명소), 감천문화마을(명소). 맛집: 시연 지역의 음식점 2곳(음식점), 직접 찍은 핀 「친구네 집」(기타) |
| 회의실 1의 일정 | 1일차: 해운대해수욕장 09:30, 음식점 1. 2일차: 감천문화마을. 3일차: 해운대해수욕장 |
| 회의실 2 「지수의 제주」 | 날짜 미정. 방장 지수, 후보지 1곳. 격리 시연용 |

### 7.2 시드 기대값 (시연 전 확인용)

| 항목 | 기대값 |
|---|---|
| 영희의 회의실 목록 (S-02) | 「부산 2박」 하나 |
| 회의실 1의 후보지 (S-04) | 5곳. 맛집 폴더에 3곳 |
| 회의실 1의 일정 항목 (S-04) | 4개. 1일차 2개, 2일차 1개, 3일차 1개 |
| 해운대해수욕장의 배지 (S-04) | 1일차, 3일차 |
| 날짜에 담지 않은 회색 핀 (S-04) | 2개 (음식점 2, 친구네 집) |
| 민수가 후보지를 담으려 함 | 담기 버튼이 없음. API-23은 403 |
| 지수가 회의실 1 주소를 엶 (S-09) | 「삭제되었거나 들어갈 수 없는 회의실입니다」 |
