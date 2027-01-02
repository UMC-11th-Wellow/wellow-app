import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/auth_token_store.dart';

http.Response respond(int status, String code, [Object? result]) => http.Response(
  jsonEncode({'isSuccess': status < 400, 'code': code, 'message': 'message', 'result': result}),
  status,
);

/// `new` 토큰만 받아 주는 서버. 재발급하면 `new`를 준다.
class FakeServer {
  http.Response? refreshResponse;
  Completer<void>? refreshGate;

  /// 재발급이 아닌 요청의 답을 늦춘다.
  Completer<void>? requestGate;

  /// 새 토큰으로 다시 보낸 요청의 답.
  http.Response? retryResponse;
  final requests = <http.Request>[];

  int get refreshCount => requests.where((r) => r.url.path.endsWith('/auth/refresh')).length;

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (request.url.path.endsWith('/auth/refresh')) {
      await refreshGate?.future;
      return refreshResponse ??
          respond(200, 'AUTH_REFRESH_SUCCESS', {
            'accessToken': 'new',
            'refreshToken': 'new-refresh',
          });
    }
    await requestGate?.future;
    return request.headers['Authorization'] == 'Bearer new'
        ? retryResponse ?? respond(200, 'OK', 'ok')
        : respond(401, 'UNAUTHORIZED');
  }
}

void main() {
  const old = AuthTokens(accessToken: 'old', refreshToken: 'old-refresh');

  late FakeServer server;
  late AuthTokenStore store;
  late ApiClient api;
  late int signedOutCount;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeServer();
    store = AuthTokenStore(const FlutterSecureStorage());
    signedOutCount = 0;
    store.signedOut.listen((_) => signedOutCount++);
    addTearDown(store.dispose);
    api = ApiClient(
      MockClient(server.handle),
      baseUrl: 'https://example.com/v1',
      tokenStore: store,
    );
  });

  Matcher throwsCode(String code) =>
      throwsA(isA<ApiException>().having((error) => error.code, 'code', code));

  test('저장한 토큰은 앱을 다시 켜도 남아 있고, 로그아웃되면 지워진다', () async {
    await store.save(old);
    final reopened = AuthTokenStore(const FlutterSecureStorage());
    expect((await reopened.read())?.accessToken, 'old');
    expect((await reopened.read())?.refreshToken, 'old-refresh');

    await reopened.signOut();
    expect(await AuthTokenStore(const FlutterSecureStorage()).read(), isNull);
  });

  test('저장된 값이 깨졌으면 로그인하지 않은 것으로 본다', () async {
    for (final broken in ['{', '{"accessToken":"a"}']) {
      FlutterSecureStorage.setMockInitialValues({'authTokens': broken});
      expect(await AuthTokenStore(const FlutterSecureStorage()).read(), isNull);
    }
  });

  test('로그인했으면 액세스 토큰을 붙이고, 아니면 붙이지 않는다', () async {
    await store.save(const AuthTokens(accessToken: 'new', refreshToken: 'r'));
    expect(await api.get('/routines'), 'ok');
    await store.signOut();
    await expectLater(api.get('/routines'), throwsCode('UNAUTHORIZED'));
    expect(server.requests.last.headers, isNot(contains('Authorization')));
    expect(server.refreshCount, 0);
  });

  test('액세스 토큰이 만료되면 재발급받아 같은 요청을 다시 보낸다', () async {
    await store.save(old);
    expect(await api.post('/routines', body: {'name': '산책'}), 'ok');
    expect(server.requests.map((r) => r.url.path), [
      '/v1/routines',
      '/v1/auth/refresh',
      '/v1/routines',
    ]);
    expect(jsonDecode(server.requests[1].body), {'refreshToken': 'old-refresh'});
    expect(jsonDecode(server.requests.last.body), {'name': '산책'});
    expect((await store.read())?.refreshToken, 'new-refresh');
    expect(signedOutCount, 0);
  });

  test('여러 요청이 함께 만료돼도 재발급은 한 번만 한다', () async {
    await store.save(old);
    expect(await Future.wait([api.get('/a'), api.get('/b'), api.get('/c')]), ['ok', 'ok', 'ok']);
    expect(server.refreshCount, 1);
  });

  test('재발급을 거절당하면 토큰을 지우고 로그인이 끊겼다고 알린다', () async {
    for (final (status, code) in [
      (401, 'AUTH_INVALID_REFRESH_TOKEN'),
      (401, 'AUTH_LOGGED_IN_ELSEWHERE'),
      (403, 'ACCOUNT_DELETING'),
    ]) {
      signedOutCount = 0;
      await store.save(old);
      server.refreshResponse = respond(status, code);
      await expectLater(api.get('/routines'), throwsCode(code));
      expect(await store.read(), isNull);
      expect(signedOutCount, 1);
    }
  });

  test('잠깐의 오류로 재발급하지 못하면 로그인을 유지한다', () async {
    await store.save(old);
    server.refreshResponse = respond(503, 'SERVICE_UNAVAILABLE');
    await expectLater(api.get('/routines'), throwsCode('SERVICE_UNAVAILABLE'));
    expect(await store.read(), old);
    expect(signedOutCount, 0);
  });

  test('재발급을 기다리는 동안 새로 로그인하면 그 로그인을 지우지 않는다', () async {
    await store.save(old);
    server
      ..refreshGate = Completer()
      ..refreshResponse = respond(401, 'AUTH_LOGGED_IN_ELSEWHERE');
    final request = expectLater(api.get('/routines'), throwsCode('AUTH_LOGGED_IN_ELSEWHERE'));
    await pumpEventQueue();
    const fresh = AuthTokens(accessToken: 'new', refreshToken: 'fresh');
    await store.save(fresh);
    server.refreshGate?.complete();
    await request;
    expect(await store.read(), fresh);
    expect(signedOutCount, 0);
  });

  test('재발급받아 다시 보낸 요청에서 로그인이 끊겨도 토큰을 지우고 알린다', () async {
    await store.save(old);
    server.retryResponse = respond(401, 'AUTH_LOGGED_IN_ELSEWHERE');
    await expectLater(api.get('/routines'), throwsCode('AUTH_LOGGED_IN_ELSEWHERE'));
    expect(server.refreshCount, 1);
    expect(await store.read(), isNull);
    expect(signedOutCount, 1);
  });

  test('답을 기다리는 동안 다른 계정으로 로그인하면 그 계정으로 다시 보내지 않는다', () async {
    await store.save(old);
    server.requestGate = Completer();
    final request = expectLater(
      api.post('/routines', body: {'name': '산책'}),
      throwsCode('UNAUTHORIZED'),
    );
    await pumpEventQueue();
    const fresh = AuthTokens(accessToken: 'new', refreshToken: 'fresh');
    await store.save(fresh);
    server.requestGate?.complete();
    await request;
    expect(server.requests, hasLength(1));
    expect(await store.read(), fresh);
    expect(signedOutCount, 0);
  });

  test('재발급을 기다리는 동안 다른 계정으로 로그인해도 앞 계정의 요청을 다시 보내지 않는다', () async {
    await store.save(old);
    server.refreshGate = Completer();
    final request = expectLater(
      api.post('/routines', body: {'name': '산책'}),
      throwsCode('UNAUTHORIZED'),
    );
    await pumpEventQueue();
    const fresh = AuthTokens(accessToken: 'new', refreshToken: 'fresh');
    await store.save(fresh);
    server.refreshGate?.complete();
    await request;
    expect(server.requests.map((r) => r.url.path), ['/v1/routines', '/v1/auth/refresh']);
    expect(await store.read(), fresh);
  });

  test('다른 기기에서 로그인했으면 재발급하지 않고 바로 로그인이 끊긴다', () async {
    await store.save(old);
    final elsewhere = ApiClient(
      MockClient((_) async => respond(401, 'AUTH_LOGGED_IN_ELSEWHERE')),
      baseUrl: 'https://example.com/v1',
      tokenStore: store,
    );
    await expectLater(elsewhere.get('/routines'), throwsCode('AUTH_LOGGED_IN_ELSEWHERE'));
    expect(await store.read(), isNull);
    expect(signedOutCount, 1);
  });
}
