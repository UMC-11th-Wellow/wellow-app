/// 서버 호출이 실패하면 언제나 이 오류 하나로 온다. 화면은 [code]로 구분한다.
class ApiException implements Exception {
  const ApiException(this.code, {this.status, this.message, this.requestId, this.details});

  /// 서버까지 닿지 못했다(인터넷 끊김, 시간 초과).
  static const networkError = 'NETWORK_ERROR';

  /// 본문을 JSON으로 바꿀 수 없어 보내지 못했다. 앱 코드의 실수다.
  static const invalidRequest = 'INVALID_REQUEST';

  /// 답은 왔지만 약속한 형식이 아니다.
  static const invalidResponse = 'INVALID_RESPONSE';

  /// 서버의 오류 코드나 위의 세 값.
  final String code;

  /// HTTP 상태. 서버에 닿지 못했으면 null이다.
  final int? status;

  /// 서버가 보낸 사용자용 문구.
  final String? message;

  /// 서버 로그에서 이 요청을 찾는 번호(응답 헤더 `X-Request-Id`). 문의할 때 함께 남긴다.
  final String? requestId;

  /// 실패한 응답의 `result`. 입력이 틀렸으면 틀린 위치가 들어 있다.
  final Object? details;

  /// 잠시 뒤에 다시 하면 될 수 있는 오류인지.
  bool get isTemporary => code == networkError || const {502, 503, 504}.contains(status);

  // 로그에 찍혀도 되도록 문구와 세부 내용은 뺀다.
  @override
  String toString() => 'ApiException($code, status: $status, requestId: $requestId)';
}

/// Riverpod은 실패한 Provider를 기본으로 10번까지 다시 부른다. 로그인 만료처럼 다시 해도
/// 안 되는 오류까지 반복하지 않도록 잠깐의 오류만 두 번 더 해 본다.
Duration? retryTemporary(int retryCount, Object error) {
  if (error is! ApiException || !error.isTemporary || retryCount >= 2) return null;
  return Duration(seconds: retryCount + 1);
}
