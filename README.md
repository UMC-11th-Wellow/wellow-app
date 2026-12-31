# wellow-app

AI 음성 루틴 메이트 iPhone 앱 **웰로우(Wellow)** 입니다. Flutter로 만들고 iPhone에 출시합니다.

## 시작하기

[Flutter 3.50.3](https://docs.flutter.dev/install)이 필요합니다. 팀이 같은 버전을 쓰도록 `pubspec.yaml`에 고정해 두어서, 버전이 다르면 `flutter pub get`이 실패합니다.

```sh
flutter pub get      # 패키지를 받고 문구 코드를 만듭니다. 처음 한 번은 꼭 실행합니다.
flutter run --dart-define-from-file=env/dev.json
```

서버에 아직 없는 API가 필요한 화면은 `env/dev.json` 대신 `env/mock.json`으로 실행하면 가짜 응답(`lib/core/network/mock_api.dart`)으로 볼 수 있습니다.

서버 주소처럼 환경마다 다른 값은 `env/dev.json`에 있습니다. VS Code에서는 F5를 누르면 자동으로 들어갑니다.

| 컴퓨터 | 실행할 수 있는 곳 |
|---|---|
| Mac | iPhone 시뮬레이터, 실제 iPhone (Xcode 필요) |
| Windows | Android 에뮬레이터, Chrome (위 명령에 `-d chrome`을 붙임) |

화면은 Windows에서도 만들 수 있습니다. Android와 웹은 개발 중에 화면을 보는 용도이고 출시하지 않습니다. iPhone 기능(마이크, 통화, 결제)은 Mac과 실제 iPhone에서 확인합니다.

## 명령어

| 명령 | 하는 일 |
|---|---|
| `dart format .` | 서식 자동 정리 |
| `flutter analyze` | 정적 분석 |
| `flutter test` | 테스트 |

PR을 올리기 전에 세 가지를 모두 실행합니다.

## 문서

- [CONTRIBUTING.md](CONTRIBUTING.md): 이슈, 브랜치, 커밋, PR, 릴리즈 순서
- [docs/CONVENTIONS.md](docs/CONVENTIONS.md): 코드 컨벤션
- [docs/RELEASE.md](docs/RELEASE.md): TestFlight 설정
- [AGENTS.md](AGENTS.md): AI 도구 작업 지침

서버 저장소는 [wellow-server](https://github.com/UMC-11th-Wellow/wellow-server)입니다.
