import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:wellow_app/core/config/app_config.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/mock_api.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = AppConfig.useMockApi ? createMockApi() : http.Client();
  ref.onDispose(client.close);
  return ApiClient(client, baseUrl: AppConfig.apiBaseUrl);
});

/// 서버 호출은 모두 여기를 거친다. 서버 응답의 `result`를 돌려주고, 요청이 실패하면 언제나
/// [ApiException]을 던진다.
class ApiClient {
  const ApiClient(
    this._client, {
    required this.baseUrl,
    this.timeout = const Duration(seconds: 15),
  });

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Object?> post(String path, {Object? body}) => _send('POST', path, body: body);

  Future<Object?> put(String path, {Object? body}) => _send('PUT', path, body: body);

  Future<Object?> patch(String path, {Object? body}) => _send('PATCH', path, body: body);

  Future<Object?> delete(String path) => _send('DELETE', path);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      method,
      Uri.parse('$baseUrl$path').replace(queryParameters: query),
      abortTrigger: abort.future,
    );
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      try {
        request.body = jsonEncode(body);
      } on JsonUnsupportedObjectError {
        throw const ApiException(ApiException.invalidRequest);
      }
    }

    final http.Response response;
    try {
      response = await _client.send(request).then(http.Response.fromStream).timeout(timeout);
    } on Exception {
      // 시간을 넘긴 요청이 뒤에서 계속 받고 있지 않게 멈춘다.
      abort.complete();
      // 인터넷 끊김, 시간 초과, 인증서 오류는 기기마다 종류가 달라 하나로 묶는다.
      throw const ApiException(ApiException.networkError);
    }

    return _unwrap(response);
  }

  /// 서버의 답은 성공과 실패 모두 `{ isSuccess, code, message, result }` 모양이다.
  Object? _unwrap(http.Response response) {
    final status = response.statusCode;
    final requestId = response.headers['x-request-id'];
    final json = _decode(response.bodyBytes);

    if (status >= 200 && status < 300) {
      if (json case {'isSuccess': true, 'result': final result}) return result;
    } else if (json case {
      'isSuccess': false,
      'code': final String code,
      'message': final String message,
      'result': final details,
    }) {
      throw ApiException(
        code,
        status: status,
        message: message,
        requestId: requestId,
        details: details,
      );
    }
    throw ApiException(ApiException.invalidResponse, status: status, requestId: requestId);
  }

  /// JSON이 아니면 null을 준다.
  Object? _decode(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
  }
}
