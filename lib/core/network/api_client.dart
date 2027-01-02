import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:wellow_app/core/config/app_config.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/auth_token_store.dart';
import 'package:wellow_app/core/network/mock_api.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = AppConfig.useMockApi ? createMockApi() : http.Client();
  ref.onDispose(client.close);
  return ApiClient(
    client,
    baseUrl: AppConfig.apiBaseUrl,
    tokenStore: ref.watch(authTokenStoreProvider),
  );
});

/// 서버 호출은 모두 여기를 거친다. 서버 응답의 `result`를 돌려주고, 요청이 실패하면 언제나
/// [ApiException]을 던진다.
///
/// 로그인했으면 액세스 토큰을 붙인다. 만료됐으면 재발급받아 한 번 더 보내고, 로그인이 끊겼으면
/// [AuthTokenStore.signOut]으로 알린다.
class ApiClient {
  ApiClient(
    this._client, {
    required this.baseUrl,
    this.tokenStore,
    this.timeout = const Duration(seconds: 15),
  });

  final http.Client _client;
  final String baseUrl;
  final AuthTokenStore? tokenStore;
  final Duration timeout;

  /// 다시 로그인해야만 풀리는 오류.
  static const _signedOutCodes = {
    'AUTH_INVALID_REFRESH_TOKEN',
    'AUTH_LOGGED_IN_ELSEWHERE',
    'ACCOUNT_DELETING',
  };

  /// 진행 중인 재발급. 리프레시 토큰은 한 번만 쓸 수 있어 동시에 여러 번 보내면 안 된다.
  Future<AuthTokens>? _refreshing;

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
    final store = tokenStore;
    final tokens = await store?.read();
    try {
      return await _request(method, path, query: query, body: body, tokens: tokens);
    } on ApiException catch (error) {
      if (store == null) rethrow;
      if (error.code == 'UNAUTHORIZED') {
        if (tokens != null) {
          // 서버가 로그인 확인에서 막아 아무것도 처리하지 않았으므로 다시 보내도 된다.
          final renewed = await _renew(store, tokens);
          return _request(method, path, query: query, body: body, tokens: renewed);
        }
        await store.signOut();
      } else if (tokens != null && _signedOutCodes.contains(error.code)) {
        await _signOut(store, tokens);
      }
      rethrow;
    }
  }

  /// [used]가 만료됐을 때 쓸 새 토큰. 그사이 다른 요청이 재발급받았으면 그 토큰을 준다.
  Future<AuthTokens> _renew(AuthTokenStore store, AuthTokens used) async {
    final current = await store.read();
    if (current != null && current != used) return current;
    return _refreshing ??= _refresh(store, used).whenComplete(() => _refreshing = null);
  }

  Future<AuthTokens> _refresh(AuthTokenStore store, AuthTokens used) async {
    try {
      final tokens = AuthTokens.tryParse(
        await _request('POST', '/auth/refresh', body: {'refreshToken': used.refreshToken}),
      );
      if (tokens == null) throw const ApiException(ApiException.invalidResponse);
      // 기다리는 동안 새로 로그인했으면 그 토큰을 덮어쓰지 않는다.
      if (await store.read() == used) await store.save(tokens);
      return tokens;
    } on ApiException catch (error) {
      if (_signedOutCodes.contains(error.code)) await _signOut(store, used);
      rethrow;
    }
  }

  /// 기다리는 동안 새로 로그인했으면 그 로그인은 지우지 않는다.
  Future<void> _signOut(AuthTokenStore store, AuthTokens used) async {
    if (await store.read() == used) await store.signOut();
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    AuthTokens? tokens,
  }) async {
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      method,
      Uri.parse('$baseUrl$path').replace(queryParameters: query),
      abortTrigger: abort.future,
    );
    if (tokens != null) request.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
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
