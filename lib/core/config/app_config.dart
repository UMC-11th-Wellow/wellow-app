/// 환경마다 다른 값. `env/*.json`에 적고 `--dart-define-from-file`로 넣는다.
/// 앱에 들어간 값은 누구나 꺼내 볼 수 있으므로 비밀값은 넣지 않는다.
abstract final class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// 빠뜨리고 실행하면 서버 호출이 조용히 실패하므로 시작할 때 알린다.
  static void check() {
    if (apiBaseUrl.isEmpty) {
      throw StateError('--dart-define-from-file=env/dev.json 을 붙여 실행해 주세요. (README 참고)');
    }
  }
}
