# 코드 구조 규칙

하나를 고칠 때 한 곳만 고치게 하려는 규칙이다. Frontend의 폴더와 의존 방향은 제안값 💡이다. 「자동」이라고 적은 것은 CI가 막으므로 리뷰에서 다시 보지 않는다.

## Backend

바탕은 [이벤트 스토밍](specs/event-storming.md)이고, 정한 이유는 [0003](decisions/0003-Backend-구조.md)에 있다. 「기능」은 이벤트 스토밍의 바운디드 컨텍스트와 같은 말이다.

기준 패키지(`com.mijeong`) 아래를 기능별로 나누고, 기능 안은 네 계층으로 나눈다. **의존은 안쪽(`domain`)으로만 향한다.**

```mermaid
flowchart LR
  P["presentation<br/>HTTP를 받는다"] --> A["application<br/>순서와 트랜잭션"]
  A --> D["domain<br/>규칙"]
  I["infrastructure<br/>DB, 다른 기능, WebSocket"] --> A
  I --> D
```

| 계층 | 하는 일 | 하지 않는 일 |
|---|---|---|
| `presentation` | 요청을 Command로 바꿔 UseCase를 부르고 응답 상태를 정한다 | 규칙 판단, 도메인과 저장소 직접 쓰기 |
| `application` | 커맨드 하나의 순서를 정한다. 트랜잭션이 여기서 시작하고 끝난다 | 규칙 판단, JPA 쓰기 |
| `domain` | 「지킬 규칙」을 판단한다. Spring과 JPA를 모르는 순수 Java | 저장, 현재 시각 구하기 |
| `infrastructure` | `domain`과 `application`이 정한 인터페이스를 실제로 구현한다 | 규칙 판단 |

### 기능

| 폴더 | 맡는 것 | 애그리거트 | 부를 수 있는 기능 | 테이블 | API |
|---|---|---|---|---|---|
| `user` | 가입, 로그인, 닉네임 | `User` | 없음 | `users`, `social_accounts` | 01~06 |
| `room` | 회의실, 일행, 초대, 편집 권한 요청, 권한 확인, 버전 번호 | `Room`, `RoomMember`, `Invite`, `EditRequest` | `user` | `rooms`, `room_members`, `invites`, `edit_requests` | 07~10, 12~21 |
| `publicplace` | 공공 장소 자료 넣기, 이름으로 찾기 | 없음 | 없음 | `public_places` | 없음 |
| `trip` | 장소 검색 화면의 API, 폴더, 태그, 후보지, 일정, 되돌리기 | `Folder`, `Tag`, `Place`, `Itinerary`, `Deletion` | `room`, `publicplace` | `folders`, `tags`, `places`, `plan_items`, `deletions`, `deletion_moved_places` | 22~35 |
| `realtime` | WebSocket 연결과 신호, 지금 접속한 사람 | `RoomPresence` (메모리에만) | `room` | 없음 | 43 |
| `history` | 변경 기록 (M1 2단계) | `ChangeLog` | `user`, `room`, `trip` | `change_logs` | 42 |

기능이 아닌 폴더는 둘이다.

- `global`: 공통 응답, 오류 처리, 보안 설정(세션, CSRF), `Clock`, `DomainEvent`. 모든 기능이 쓸 수 있고, `global`은 어떤 기능도 모른다.
- `state`: 회의실 상태(API-11). `user`, `room`, `trip`, `realtime`의 `QueryUseCase`를 모아 읽기만 하고 저장하지 않는다. `presentation`과 `application`만 둔다. `REPEATABLE READ` 읽기 전용 트랜잭션을 여기서 연다 ([07](specs/07_data_ERD.md) 1장).

- 규칙이 없는 `publicplace`에는 `domain`을 두지 않는다. HTTP로 받는 것이 없는 `publicplace`에는 `presentation`도 없다. `realtime`의 WebSocket 연결은 `infrastructure`에 둔다.
- 장소 검색(API-22)은 일행인지와 이미 담은 곳인지도 알아야 해서 `trip`이 받고, 찾는 일만 `publicplace`에 맡긴다.
- API-36~41은 M1에서 만들지 않으므로 둘 곳도 만들 때 정한다. 아직 만들지 않는 기능과 계층의 빈 폴더는 만들지 않는다.

### 폴더 모양

`trip`의 「일정」이다. 다른 것도 같은 모양이다.

```text
com.mijeong.trip
├─ presentation/
│  ├─ PlanItemController
│  └─ request/AddPlanItemRequest
├─ application/
│  ├─ command/AddPlanItemCommand
│  ├─ usecase/     ItineraryCommandUseCase, ItineraryQueryUseCase, PlanItemView   ← 밖에 여는 문
│  ├─ service/     ItineraryCommandService, ItineraryQueryService
│  └─ port/        RoomPort, EditableRoom, PublicPlacePort                        ← 밖에 부탁하는 문
├─ domain/
│  ├─ model/       Itinerary, PlanItem
│  ├─ repository/  ItineraryRepository
│  └─ event/       TripContentChangedEvent (2단계)
└─ infrastructure/
   ├─ persistence/ PlanItemJpaEntity, SpringDataPlanItemRepository, ItineraryRepositoryAdapter
   ├─ adapter/     RoomAdapter, PublicPlaceAdapter, RoomTripPlanAdapter
   └─ event/       이벤트 리스너. 듣는 기능에만 둔다 (예: `room`, `realtime`, `history`)
```

| 이벤트 스토밍 | 코드 |
|---|---|
| 커맨드 | `application/usecase`의 메서드. 예: `addItem()` |
| 애그리거트와 지킬 규칙 | `domain/model`의 클래스와 그 메서드. 예: `itinerary.add()` |
| 이벤트 | 상태 변경. 다른 기능이 듣는 것만 `domain/event`의 record |
| 정책 | 기능 안이면 `application/service`에서 이어서 부르고, 기능 사이면 아래 「기능 사이에 걸친 일」 |
| 조회 | `QueryUseCase`와 `View` record |

### 규칙

1. **안쪽은 바깥을 모른다.** (자동) `domain`은 다른 계층과 Spring, JPA를 모른다. `application`은 `infrastructure`, `presentation`, JPA를 모른다. `presentation`은 `domain/model`, `domain/repository`, `infrastructure`를 모른다.
2. **다른 기능은 `application/usecase`와 `domain/event`로만 안다.** (자동) 다른 기능을 아는 코드는 `infrastructure`에만 둔다. `state`의 `application`과, `trip`이 `room`의 `TripPlanPort`를 구현하는 것만 예외다.
3. **위 표에 있는 기능과 방향만 쓴다.** (자동) 표에 없는 기능 폴더, 네 계층이 아닌 폴더(예: `trip/util`), 두지 않기로 한 계층도 막는다. 새 기능, 계층, 방향이 필요하면 이 문서와 검사를 함께 고친다.
4. **도메인 클래스와 JPA 클래스를 나눈다.** 서로 바꾸는 곳은 `RepositoryAdapter` 하나다. `infrastructure/persistence`의 클래스에는 `public`을 붙이지 않는다. `View`에는 도메인의 enum 대신 글자를 담는다.
5. **값은 뜻이 있는 메서드로 바꾼다.** (자동) 예: `changeMemo()`. public setter를 두지 않는다. Lombok은 쓰되 `@Setter`와 `@Data`는 쓰지 않는다.
6. **회의실을 바꾸는 트랜잭션은 회의실 줄부터 잠근다.** 잠그기 전에 회의실이나 일행을 엔티티로 읽지 않는다. JPA가 기억해 둔 옛 값을 돌려줄 수 있다. 초대 코드로 입장할 때는 회의실 번호만 읽고 잠근 다음에 나머지를 읽는다 (T-22).

### 한 번 따라가기: 날짜에 담기 (API-31)

| 순서 | 곳 | 하는 일 |
|---|---|---|
| 1 | `PlanItemController` | 요청을 `AddPlanItemCommand`로 바꿔 `addItem()`을 부른다 |
| 2 | `ItineraryCommandService` | 트랜잭션을 시작하고 `roomPort.lockForEdit(roomId, userId)`를 부른다 |
| 3 | `RoomAdapter` → `room`의 `RoomEditUseCase` | 회의실 줄을 먼저 잠그고 일행인지, 편집할 수 있는지 확인한다. 여행 일수를 돌려준다 |
| 4 | `ItineraryCommandService` | 후보지가 이 회의실의 것인지 확인하고, 회의실의 일정 전체를 `Itinerary`로 읽는다 |
| 5 | `Itinerary.add()` | 일차가 여행 일수 안인지 보고, 넣을 자리를 정해 순서를 0부터 다시 매긴다 |
| 6 | `ItineraryRepositoryAdapter` | 새 항목과 순서가 바뀐 항목만 저장한다 |
| 7 | `roomPort.raiseVersion(roomId)` | 버전을 1 올린다. `room`이 `RoomVersionRaisedEvent`를 낸다 |
| 8 | 커밋 뒤 `realtime`의 리스너 | 그 회의실의 모든 연결에 새 버전을 보낸다 |

2부터 7까지가 한 트랜잭션이다.

### 기능 사이에 걸친 일

| 방법 | 언제 |
|---|---|
| **Port로 부르기** | 답이 필요하다. 부르는 기능의 `application/port`에 인터페이스를 두고, 그 기능의 `infrastructure/adapter`가 상대의 UseCase를 불러 구현한다 |
| **거꾸로 시키기** | `room`이 `trip`에 시키고 결과를 받는다. `room`의 `TripPlanPort`를 `trip`의 `RoomTripPlanAdapter`가 구현한다 |
| **이벤트, 함께** | 같이 저장되어야 한다. `@EventListener` |
| **이벤트, 커밋 뒤** | 저장이 확정된 뒤 바깥으로 보낸다. `@TransactionalEventListener(AFTER_COMMIT)` |

| 일 | 방법 |
|---|---|
| 권한 확인, 회의실 줄 잠금, 버전 올리기 | `trip`이 `room`을 Port로 부름 |
| 회의실을 만들 때 기본 폴더와 태그 5개 넣기 (API-08) | 거꾸로 시키기 |
| 기간을 줄일 때 일정을 날짜 미정 칸으로 옮기고 옮긴 개수 돌려주기 (API-09) | 거꾸로 시키기 |
| 회의실을 지우기 전에 여행 계획의 자료 모두 지우기 (API-10) | 거꾸로 시키기 |
| 닉네임을 바꾸면 참여 중인 회의실의 버전 올리기 (API-06) | `user`의 `NicknameChangedEvent`를 `room`이 함께 |
| 바꾼 내용을 변경 기록에 적기 | `RoomContentChangedEvent`, `TripContentChangedEvent`를 `history`가 함께 |
| 회의실을 지우면 변경 기록도 지우기 (API-10) | `room`의 `RoomDeletedEvent`를 `history`가 함께 |
| 버전이 오르면 WebSocket 신호 보내기 (API-43) | `room`의 `RoomVersionRaisedEvent`를 `realtime`이 커밋 뒤에 |
| 내보내거나 나가거나 회의실을 지우면 연결 끊기 (API-10, 20, 21) | `room`의 `MemberLeftEvent`, `RoomDeletedEvent`를 `realtime`이 커밋 뒤에 |

- 신호를 보내는 리스너는 연결마다 있는 대기줄에 신호를 넣기만 하고 바로 끝난다. 보내는 일은 요청과 따로 하고, 한 연결 안에서는 순서를 지킨다. 느린 연결 하나가 저장이나 다른 사람의 신호를 막지 않는다 (08 API-43).
- 이 리스너에 `@Async`를 붙이지 않는다. 대기줄에 넣는 순서가 뒤바뀔 수 있다.
- 커밋 뒤의 리스너는 오류를 기록만 하고 밖으로 던지지 않는다. 신호를 못 보내도 저장은 성공이다.
- 기능 사이에는 외래 키를 걸지 않고 번호만 저장한다 ([07](specs/07_data_ERD.md) 1장).

## Frontend

강사님의 프론트 수업 자료에 있는 FSD(Feature-Sliced Design)를 따른다. 맡은 일에 따라 층을 나누고, **위층이 아래층만 가져다 쓴다.**

```text
app/           Next.js 주소. 제목을 정하고 _pages의 화면을 연결하기만 한다
src/
├─ _app/       모든 화면에 적용하는 틀과 스타일
├─ _pages/     주소 하나의 화면
├─ widgets/    여러 조각을 합친 큰 블록
├─ features/   이용자가 하는 행동 하나
├─ entities/   다루는 대상을 읽고 보여 주기
└─ shared/     어디서나 쓰는 것. ui/, lib/, api/ (서버 호출, WebSocket, 자동 생성 타입)
```

`src` 바로 아래에는 이 여섯 폴더만 둔다. (자동) `src/app`이나 `src/pages`를 만들면 Next.js의 주소 폴더와 섞이므로 만들지 않는다. 아직 쓰지 않는 폴더는 만들지 않는다.

`_app`과 `shared`를 뺀 네 층은 아래 표의 이름으로 폴더를 나누고, 그 안을 `ui`(화면 조각), `model`(상태와 판단), `api`(부를 API)로 나눈다. 셋 가운데 필요한 것만 만든다. 파일 이름은 `login-form.tsx`처럼 소문자와 `-`로 쓴다. 표에 없는 이름이 필요하면 표에 먼저 더한다.

| 층 | 이름 | 맡는 것 |
|---|---|---|
| `_pages` | `home`, `login`, `signup` | 첫 화면, S-01 |
| | `rooms`, `create-room` | S-02, S-03 |
| | `room` | S-04. 위젯을 합치고, 고른 일차와 태그처럼 위젯들이 함께 쓰는 상태를 맡는다. 카드를 날짜로 끌어다 놓기도 여기서 잇는다 |
| | `join-room`, `room-settings` | S-06, S-07 |
| | `my-info`, `not-found` | 내 정보, 없는 주소 안내(S-09) |
| `widgets` | `place-folders` | S-04의 장소 검색, 폴더, 후보지 카드 |
| | `day-plan` | S-04의 날짜별 일정 |
| | `room-map` | S-04의 지도, 핀, 일차·태그 필터 |
| | `room-members` | S-05의 초대 링크, 일행, 권한 |
| | `change-log` | S-04의 변경 기록 (M1 2단계) |
| | `top-menu` | 로그인한 뒤의 화면에 함께 쓰는 위쪽 메뉴. 회의실 화면(S-04)의 위쪽 막대는 아니다 |
| `features` | `login`, `signup`, `create-room`, `add-place`처럼 | [이벤트 스토밍](specs/event-storming.md)의 커맨드에서 출발한다. 커맨드 수만큼 만들지는 않는다 |
| `entities` | `user`, `room`, `place`, `plan-item` | 폴더와 태그는 `place`에 둔다. API-11은 `room`에서만 부른다 |

- 안내 화면(S-09)과 「되돌리기」 안내는 공용 조각을 `shared/ui`에 두고 위층에서 쓴다.
- API-11은 회의실의 내용을 한꺼번에 준다. `_pages/room`이 `entities/room`으로 받아 위젯에 나눠 준다. 위젯마다 따로 부르지 않는다.
- 한 화면에서만 쓰는 조각은 그 화면의 `_pages`에 둔다. 두 곳에서 쓰게 되면 알맞은 층으로 옮긴다.

1. **아래층만 import한다. 같은 층의 다른 폴더는 import하지 않는다.** (자동) 후보지 카드에 「담기」 버튼을 넣을 때처럼 함께 써야 하면 위층에서 합친다. 카드는 버튼 자리만 비워 두고 위젯이 넣는다.
2. **다른 폴더는 그 폴더의 `index.ts`로만 가져온다.** (자동) 같은 폴더 안에서는 상대 경로를 쓴다.
3. **서버를 부르는 함수와 WebSocket 연결은 `shared/api`에만 둔다.** (자동) 오류, 로그인 만료, 다시 연결하기를 한 곳에서 처리하기 위해서다. 어떤 API를 부를지는 `entities`와 `features`의 `api`에 적고, `@/shared/api`의 `request`를 쓴다.
4. **`app`은 `_app`과 `_pages`만 import한다.** (자동)

## 한 곳에만 두는 규칙

| 규칙 | 있는 곳 |
|---|---|
| 일행인지, 권한이 맞는지 확인 | Backend `room`의 UseCase가 제공하는 확인 메서드 하나 |
| 회의실 줄 잠금과 버전 올리기 | Backend `room`의 `RoomEditUseCase` |
| 오류 응답 모양과 에러 코드 | Backend `global` |
| 지금 시각 | 주입받은 `Clock`. `now()`를 바로 부르지 않는다 |
| 일차별 핀 색 | Frontend `shared` |
| 자동 저장, 입력 중인 칸을 새 내용으로 덮지 않기 | Frontend `shared`. 메모뿐 아니라 후보지와 회의실 이름도 함께 쓴다 |
| 「되돌리기」 안내 | Frontend `shared` |

- 한 번만 쓰는 공통 코드나 구현이 하나뿐인 인터페이스는 만들지 않는다. Backend의 UseCase, Repository, Port는 예외다.
- 동시 수정에 JPA의 `@Version`을 쓰지 않는다. 저장을 막지 않고 나중에 저장한 것을 남기기로 했다 ([0001](decisions/0001-동기화-방식.md)).
- 일부러 단순하게 만든 곳에는 `// 한계: 무엇이 안 되는지, 언제 바꿀지`를 적는다.

## 자동 검사

둘 다 CI의 `test`에서 실행한다.

**Backend:** ArchUnit으로 만든 `src/test/java/com/mijeong/ArchitectureTest.java`가 확인한다. 전체 테스트에 들어 있다. 내 PC에서 이것만 볼 때는 레포 폴더에서 `.\gradlew.bat test --tests "*ArchitectureTest"`로 실행하고, MySQL은 없어도 된다.

**Frontend:** 둘로 나눠 확인한다. 내 PC에서는 레포 폴더에서 실행한다.

- `npm run fsd`: Steiger가 1번과 2번을 확인한다. 한 곳에서만 쓰는 폴더를 합치라는 규칙(`fsd/insignificant-slice`)은 수업 예제처럼 꺼 둔다 💡.
- `python .github/scripts/structure_check.py`: Steiger가 보지 않는 여섯 폴더의 이름, 3번, 4번을 확인한다. Windows에서 `python`이 안 되면 `py`를 쓴다.

세 검사 모두 리플렉션처럼 돌려 부르는 것은 찾지 못한다. 통과시키려고 검사를 느슨하게 바꾸지 않는다. 규칙이 맞지 않으면 이 문서부터 고친다.
