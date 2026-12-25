import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';

ApiClient clientWith(MockClientHandler handler) => ApiClient(
  MockClient(handler),
  baseUrl: 'https://example.com/v1',
  timeout: const Duration(milliseconds: 50),
);

http.Response json(Object? body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'x-request-id': 'req-1'});

http.Response success(Object? result, [int status = 200]) =>
    json({'isSuccess': true, 'code': 'OK', 'message': '요청에 성공했어요.', 'result': result}, status);

Matcher throwsApi(String code, {int? status, String? message, String? requestId}) => throwsA(
  isA<ApiException>()
      .having((e) => e.code, 'code', code)
      .having((e) => e.status, 'status', status)
      .having((e) => e.message, 'message', message)
      .having((e) => e.requestId, 'requestId', requestId),
);

void main() {
  test('주소와 본문을 만들어 보내고 응답의 result를 돌려준다', () async {
    late http.Request sent;
    final api = clientWith((request) async {
      sent = request;
      return success({'name': '산책'}, 201);
    });

    expect(await api.post('/routines', body: {'name': '산책'}), {'name': '산책'});
    expect(sent.url.toString(), 'https://example.com/v1/routines');
    expect(sent.headers['Content-Type'], startsWith('application/json'));
    expect(jsonDecode(sent.body), {'name': '산책'});

    await api.get('/routines', query: {'date': '2026-12-23'});
    expect(sent.url.toString(), 'https://example.com/v1/routines?date=2026-12-23');
  });

  test('돌려줄 내용이 없는 성공은 null을 준다', () async {
    expect(await clientWith((_) async => success(null)).delete('/routines/1'), isNull);
  });

  test('서버 오류의 코드, 문구, 세부 내용과 헤더의 요청 번호를 그대로 전한다', () {
    final api = clientWith(
      (_) async => json({
        'isSuccess': false,
        'code': 'VALIDATION_ERROR',
        'message': '입력한 값을 확인해 주세요.',
        'result': [
          {'path': 'name'},
        ],
      }, 400),
    );
    expect(
      api.post('/routines'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'VALIDATION_ERROR')
            .having((e) => e.status, 'status', 400)
            .having((e) => e.message, 'message', '입력한 값을 확인해 주세요.')
            .having((e) => e.requestId, 'requestId', 'req-1')
            .having((e) => e.details, 'details', [
              {'path': 'name'},
            ]),
      ),
    );
  });

  test('약속한 형식이 아닌 답은 INVALID_RESPONSE로 알린다', () {
    for (final (body, status) in [
      ('<html>', 502),
      ('<html>', 200),
      ('', 200),
      ('{"name":"산책"}', 200),
      ('{"isSuccess":false,"code":"NOT_FOUND","message":"","result":null}', 200),
      ('{"error":{"code":"NOT_FOUND","message":""}}', 404),
    ]) {
      expect(
        clientWith((_) async => http.Response.bytes(utf8.encode(body), status)).get('/routines'),
        throwsApi(ApiException.invalidResponse, status: status),
      );
    }
  });

  test('인터넷이 끊기거나 답이 늦으면 NETWORK_ERROR로 알린다', () {
    expect(
      clientWith((_) => throw http.ClientException('offline')).get('/routines'),
      throwsApi(ApiException.networkError),
    );
    expect(
      clientWith((_) => Completer<http.Response>().future).get('/routines'),
      throwsApi(ApiException.networkError),
    );
  });

  test('JSON으로 바꿀 수 없는 본문은 보내지 않고 INVALID_REQUEST로 알린다', () {
    final api = clientWith((_) async => fail('보내면 안 된다'));
    expect(
      api.post('/routines', body: {'date': DateTime.utc(2026, 12, 23)}),
      throwsApi(ApiException.invalidRequest),
    );
  });

  test('시간을 넘긴 요청은 뒤에서 계속 받지 않고 멈춘다', () async {
    final client = _HangingClient();
    final api = ApiClient(
      client,
      baseUrl: 'https://example.com/v1',
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(api.get('/routines'), throwsApi(ApiException.networkError));
    await expectLater((client.sent as http.Abortable).abortTrigger, completes);
  });

  test('잠깐의 오류만 두 번까지 자동으로 다시 시도한다', () {
    const offline = ApiException(ApiException.networkError);
    expect(retryTemporary(0, offline), isNotNull);
    expect(retryTemporary(1, offline), isNotNull);
    expect(retryTemporary(2, offline), isNull);
    expect(retryTemporary(0, const ApiException('SERVICE_UNAVAILABLE', status: 503)), isNotNull);
    expect(retryTemporary(0, const ApiException('UNAUTHORIZED', status: 401)), isNull);
    expect(retryTemporary(0, StateError('bug')), isNull);
  });
}

/// 답을 영원히 주지 않는 서버.
class _HangingClient extends http.BaseClient {
  late http.BaseRequest sent;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    sent = request;
    return Completer<http.StreamedResponse>().future;
  }
}
