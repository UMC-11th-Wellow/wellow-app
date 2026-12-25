# 코드 컨벤션

바꾸고 싶은 규칙은 이슈로 제안합니다. 합의하면 이 문서와 `analysis_options.yaml`을 같은 PR에서 고칩니다.

**(자동)** 이 붙은 규칙은 `dart format`이나 `flutter analyze`가 잡고, 나머지는 리뷰에서 봅니다.

## 1. 원칙

1. 읽기 쉬운 코드가 먼저입니다. 영리한 한 줄보다 평범한 세 줄이 낫습니다.
2. 화면은 보여 주는 일만 합니다. 서비스 규칙은 서버가 정합니다.
3. 필요해졌을 때 만듭니다. 미리 추상화하지 않습니다.

## 2. 폴더 구조

```
lib/
  main.dart       앱 시작
  app/            앱 전체 설정과 화면 이동(router.dart)
  core/
    config/       환경마다 다른 값(app_config.dart)
    design/       색, 글자, 간격, 테마
    l10n/         화면 문구(app_ko.arb)
    network/      서버 호출(ApiClient)과 공통 오류(ApiException)
    widgets/      두 기능 이상이 쓰는 위젯(ErrorView 등)
  features/
    <기능>/       기능 하나에 폴더 하나
test/             lib와 같은 폴더 구조
env/              환경별 값(dev.json)
```

기능 폴더는 필요한 것만 만듭니다.

```
features/routine/
  routine.dart      다른 곳에 공개할 것만 export
  data/             서버 호출과 저장
  application/      상태(Notifier)
  presentation/     화면과 위젯
```

- 의존 방향은 `app → features → core`입니다. `core`는 `features`를 가져오지 않습니다.
- 다른 기능은 `routine.dart` 같은 공개 파일로만 가져옵니다.
- `presentation`은 `data`를 직접 부르지 않고 `application`을 거칩니다.
- 두 기능 이상이 쓰는 위젯은 `core/widgets`에 둡니다.

## 3. 이름

| 대상 | 규칙 | 예 |
|---|---|---|
| 파일·폴더 | snake_case | `routine_list_screen.dart` |
| 클래스·타입 | UpperCamelCase | `RoutineCard` |
| 변수·함수·상수 | lowerCamelCase | `startCall`, `defaultLimit` |
| 화면 | `…Screen` | `RoutineListScreen` |
| 상태 | `…Notifier`, `…Provider` | `RoutineListNotifier`, `routineListProvider` |
| 문구 키 | 기능 이름으로 시작 | `routineAddTitle` |
| 이미지·아이콘 | `img_…`, `ic_…` | `ic_call.svg` |

- 참·거짓 값은 `is`, `has`, `can`, `should`로 시작합니다.
- 줄임말은 `id`, `url`처럼 널리 쓰는 것만 씁니다.

## 4. Dart

- 서식은 `dart format`이 정합니다(한 줄 100자). **(자동)**
- import는 `package:wellow_app/…` 경로로 씁니다. **(자동)**
- 문자열은 작은따옴표, 바뀌지 않는 지역 변수는 `final`을 씁니다. **(자동)**
- `print`를 쓰지 않습니다. **(자동)**
- `Future`는 `await`하거나 `unawaited(...)`로 의도를 밝힙니다. **(자동, `async` 함수 안에서만)**
- `!`(null 아님 단언), `late`, `dynamic`은 피합니다. 꼭 필요하면 이유를 주석으로 남깁니다.
- 모델은 값을 바꿀 수 없게 만듭니다(`final` 필드).
- 주석에는 코드만 봐서는 알 수 없는 이유를 적습니다.

## 5. 위젯과 상태

- Material 위젯은 `package:material_ui/material_ui.dart`에서 가져옵니다.
- 기본은 `StatelessWidget`, Provider를 읽으면 `ConsumerWidget`입니다. `StatefulWidget`은 애니메이션이나 입력 컨트롤러처럼 그 화면에서만 쓰는 상태에 씁니다.
- 화면 조각은 함수가 아니라 위젯 클래스로 나눕니다.
- 상태는 Riverpod `Notifier`나 `AsyncNotifier`로 만듭니다. `build`에서는 `ref.watch`, 버튼을 눌렀을 때는 `ref.read`를 씁니다.
- 서버 데이터를 보여 주는 화면은 **로딩, 빈 상태, 오류** 세 가지를 모두 만듭니다. 오류 화면은 `ErrorView`를 씁니다.
- 통화 상태는 위젯이 아니라 Provider에 둡니다. 화면이 다시 그려져도 통화가 끊기지 않게 하기 위해서입니다.

## 6. 디자인

- 색은 `WellowColors`, 글자는 `WellowTextStyles`, 간격은 `WellowSpacing`만 씁니다. 화면 코드에 `Color(0xFF…)`나 글자 크기 숫자를 직접 쓰지 않습니다.
- 이름은 Figma와 같게 씁니다. Figma의 `on_surface`는 `WellowColors.onSurface`, `T3`는 `WellowTextStyles.t3`입니다.
- 필요한 값이 없으면 Figma 변수를 확인해 토큰으로 추가합니다. Figma에도 없으면 디자이너에게 묻습니다.
- 웰리 이미지와 음성은 승인된 원본만 씁니다.

## 7. 문구

- 화면에 보이는 글은 모두 `lib/core/l10n/app_ko.arb`에 둡니다. 고친 뒤 `flutter pub get`을 실행하면 코드에 반영됩니다.
- 해요체로 씁니다. "치료", "상담", "진단"이라는 말은 쓰지 않습니다.

## 8. 화면 크기와 접근성

- 기기 이름이 아니라 화면 너비로 배치를 바꿉니다. 좁은 화면(320pt)과 펼친 iPhone Duo처럼 넓은 화면(840pt)에서 모두 확인합니다.
- 접고 펼 때 입력하던 글, 스크롤 위치, 통화가 유지되어야 합니다.
- 누르는 영역은 44×44pt 이상으로 만들고, 아이콘 버튼에는 VoiceOver가 읽을 이름을 붙입니다.
- 글자 크기를 2배로 키워도 잘리지 않아야 합니다.
- 상태를 색만으로 구분하지 않습니다.

## 9. 서버 연결

- 서버 주소는 `AppConfig.apiBaseUrl`에서 읽습니다. 코드에 주소를 직접 쓰지 않고, 새 값은 `env/*.json`과 `AppConfig`에 함께 추가합니다. 비밀값은 넣지 않습니다.
- 서버와의 약속은 서버의 API 문서(`/docs`)가 기준입니다. 필요한 API가 없으면 서버 이슈를 먼저 만듭니다.
- 서버는 `apiClientProvider`로만 부릅니다. 성공하면 응답의 `result`만 돌아오고, 실패하면 종류와 상관없이 `ApiException`이 옵니다.

  ```dart
  try {
    await ref.read(apiClientProvider).post('/routines', body: {'name': name});
  } on ApiException catch (error) {
    if (error.code == 'ROUTINE_LIMIT_REACHED') { /* 이 화면에서만 다르게 할 일 */ }
    // 그 밖에는 errorMessage(l10n, error)를 보여 줍니다.
  }
  ```

- 오류는 `code`로 구분합니다. 서버의 `message`는 그대로 보여 주기만 하고 글자를 비교하지 않습니다.
- 인터넷 끊김과 시간 초과는 `NETWORK_ERROR`입니다. 이때 저장 요청은 서버에서 이미 처리됐을 수도 있으니 자동으로 다시 보내지 않습니다.
- 화면을 불러오는 Provider는 잠깐의 오류일 때만 두 번까지 자동으로 다시 시도합니다(`retryTemporary`). `build` 안에서는 조회만 합니다.
- 오류를 문의하거나 기록할 때는 `ApiException.requestId`(응답 헤더 `X-Request-Id`)를 남깁니다.
- 시각은 UTC로 받아 기기 시간대로 보여 줍니다. 웰로우의 하루는 새벽 4시에 바뀝니다.

## 10. 개인정보와 권한

- 로그인 토큰은 Keychain에만 저장합니다.
- 대화 내용, 이메일, 토큰을 로그나 분석 도구로 보내지 않습니다.
- 마이크와 알림 권한은 필요한 순간에 이유를 설명하고 요청합니다. 거절해도 앱을 쓸 수 있어야 합니다.
- 분석·광고·오류 수집 도구를 넣기 전에 수집 항목과 동의 문구를 이슈에서 확인합니다.

## 11. 테스트

- 계산과 상태는 단위 테스트, 화면은 위젯 테스트로 확인합니다.
- 화면 테스트는 좁은 크기와 넓은 크기에서 모두 돌립니다. 예: `test/features/home/home_screen_test.dart`
- 테스트 이름은 동작을 한국어 문장으로 씁니다: `testWidgets('루틴이 없으면 안내가 나온다', …)`
- 서버와 마이크는 가짜 구현으로 바꿔서 테스트합니다.
- 실제 iPhone에서만 확인되는 것은 PR에 기기와 결과를 적습니다. 못 했으면 못 했다고 적습니다.
