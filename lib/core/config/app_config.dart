/// 환경마다 다른 값. `env/*.json`에 적고 `--dart-define-from-file`로 넣는다.
/// 앱에 들어간 값은 누구나 꺼내 볼 수 있으므로 비밀값은 넣지 않는다.
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// 서버 대신 앱 안의 가짜 응답을 쓴다. 서버 API가 나오기 전에 화면을 볼 때만 켠다(`env/mock.json`).
  static const useMockApi = bool.fromEnvironment('USE_MOCK_API');

  /// 카카오 네이티브 앱 키. 비어 있으면 카카오 로그인을 시작하지 않고 실패로 안내한다.
  /// 값을 넣을 때 `ios/Runner/Info.plist`의 URL 스킴에 `kakao{네이티브 앱 키}`도 추가한다.
  static const kakaoNativeAppKey = String.fromEnvironment('KAKAO_NATIVE_APP_KEY');

  /// Google iOS 클라이언트 ID. 비어 있으면 Google 로그인을 시작하지 않고 실패로 안내한다.
  /// 값을 넣을 때 `ios/Runner/Info.plist`의 URL 스킴에 거꾸로 쓴 클라이언트 ID도 추가한다.
  /// 스킴 없이 로그인을 시작하면 앱이 꺼진다.
  static const googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  /// 빠뜨리고 실행하면 서버 호출이 조용히 실패하므로 시작할 때 알린다.
  static void check() {
    if (apiBaseUrl.isEmpty) {
      throw StateError('--dart-define-from-file=env/dev.json 을 붙여 실행해 주세요. (README 참고)');
    }
  }
}
