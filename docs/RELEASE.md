# TestFlight 설정

릴리즈 순서는 [CONTRIBUTING.md](../CONTRIBUTING.md#릴리즈)에 있습니다. 이 문서는 TestFlight 업로드를 켜는 방법입니다.

`vX.Y.Z` 태그를 올리면 `release` 워크플로가 이렇게 움직입니다.

1. 태그가 `main`에 있고 `pubspec.yaml`의 버전과 같은지 확인합니다.
2. 서식, 분석, 테스트, iOS 빌드를 다시 검사합니다.
3. TestFlight가 켜져 있으면 승인을 받은 뒤 앱을 서명해서 올립니다.
4. 병합한 PR 목록으로 GitHub 릴리즈를 만듭니다.

> TestFlight 업로드(3번)는 Apple Developer 계정이 아직 없어서 실제로 돌려 보지 못했습니다. 계정을 만들면 아래 순서로 설정하고 첫 릴리즈에서 확인합니다.

## 켜는 방법

1. [Apple Developer Program](https://developer.apple.com/programs/)에 가입합니다.
2. 번들 ID `com.wellow.ios`를 등록하고 [App Store Connect](https://appstoreconnect.apple.com)에서 앱을 만듭니다. **앱을 올린 뒤에는 번들 ID를 바꿀 수 없으므로** 먼저 확정합니다.
3. 테스트용 iPhone을 한 대 이상 Apple Developer 계정에 등록합니다. 자동 서명에 필요합니다.
4. App Store Connect의 **사용자 및 액세스 → 통합**에서 팀 API 키를 만듭니다. 역할은 Admin입니다. `.p8` 파일은 한 번만 받을 수 있습니다.
5. GitHub 저장소의 **Settings → Environments → testflight**에서 설정합니다. 이 환경은 `v`로 시작하는 태그에서만 쓸 수 있습니다.
   - **Required reviewers**에 승인할 사람을 넣고 **Prevent self-review**를 켭니다. 켜지 않으면 PR 승인 없이 태그만 올려서 서명 키를 쓸 수 있습니다.
   - **Environment secrets**에 아래 값을 넣습니다. 저장소 전체 비밀값(Repository secrets)에는 넣지 않습니다.

   | 이름 | 값 |
   |---|---|
   | `APP_STORE_CONNECT_KEY_ID` | API 키 ID |
   | `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID |
   | `APP_STORE_CONNECT_PRIVATE_KEY` | `.p8` 파일 내용 전체 |
   | `APPLE_TEAM_ID` | Apple 팀 ID |

6. **Settings → Rules → Rulesets**에서 `v*` 태그 규칙을 만들어 태그를 만들 수 있는 사람을 정하고, 수정과 삭제를 막습니다. 태그가 `main` 밖의 커밋을 가리키면 그 커밋에 든 워크플로가 서명 키를 쓰게 되기 때문입니다. 승인자는 승인하기 전에 태그의 커밋이 `main`에 있는지 확인합니다.
7. **Settings → Secrets and variables → Actions → Variables**에 `TESTFLIGHT_ENABLED`를 `true`로 추가합니다.

## 출시 전에 바꿀 것

- 앱 아이콘: 지금은 Flutter 기본 아이콘입니다. 디자인이 확정되면 `ios/Runner/Assets.xcassets/AppIcon.appiconset`을 바꿉니다.
- 서버 주소: 운영 서버가 아직 없어서 릴리즈도 `env/dev.json`(개발 서버)을 씁니다. 운영 서버가 생기면 `env/prod.json`을 만들고 `release.yml`을 바꿉니다.
- 빌드 번호는 `실행 번호.시도 횟수`(예: `12.1`)로 자동으로 올라갑니다.
