import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:wellow_app/core/config/app_config.dart';
import 'package:wellow_app/core/network/api_exception.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return ApiClient(client, baseUrl: AppConfig.apiBaseUrl);
});

/// 서버 호출은 모두 여기를 거친다. JSON을 돌려주고, 요청이 실패하면 언제나 [ApiException]을 던진다.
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

    final json = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) return json;
    throw _toException(response.statusCode, json);
  }

  Object? _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException(ApiException.invalidResponse, status: response.statusCode);
    }
  }

  ApiException _toException(int status, Object? json) {
    if (json case {
      'error':
          {'code': final String code, 'message': final String message} &&
          final Map<String, Object?> error,
    }) {
      final requestId = error['requestId'];
      return ApiException(
        code,
        status: status,
        message: message,
        requestId: requestId is String ? requestId : null,
        details: error['details'],
      );
    }
    return ApiException(ApiException.invalidResponse, status: status);
  }
}
