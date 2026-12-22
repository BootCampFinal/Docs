# 05 서비스 정책

> 보관, 삭제, 나이, 외부 서비스의 약관에서 나온 규칙. 정책 번호 P의 원본이다.

상태: 일부 (2026-12-22, 팀 확인 전)

| 번호 | 정책 | 근거 |
|---|---|---|
| P-01 | 구글 장소 정보는 장소 ID만 기한 없이 저장한다. 가게 이름과 주소는 저장하지 않는다. 좌표는 30일 안에 지운다 | [구글 장소 정보 정책](https://developers.google.com/maps/documentation/places/web-service/policies?hl=ko), D-04 |
| P-02 | 인스타그램 링크의 내용을 가져오지 않는다. 사용자가 가진 파일만 받는다 | [Meta 문서](https://developers.facebook.com/docs/instagram-platform/oembed), D-03 |
| P-03 | 유튜브는 공개 영상만 받는다 | [Gemini 영상 이해 문서](https://ai.google.dev/gemini-api/docs/video-understanding) |
| P-04 | 가입은 만 18세 이상만 한다 | 프로토타입 단계에서 Gemini 약관을 확인해 정한 규칙 |
| P-05 | 💡 올린 사진과 영상 파일은 분석이 끝나면 지운다 | ❓ 팀 확인 필요 |
| P-06 | 예시 자료와 시연 자료에 실제 사람의 이름과 연락처를 쓰지 않는다 | |

## 정해야 할 것

- ❓ 방과 계정을 지웠을 때 자료를 언제 지우는지
- ❓ 가입 없이 들어온 참여자의 닉네임을 언제까지 보관하는지
