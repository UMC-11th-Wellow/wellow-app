import 'package:flutter_test/flutter_test.dart';
import 'package:wellow_app/core/config/app_config.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/mock_api.dart';

void main() {
  final api = ApiClient(createMockApi(), baseUrl: 'https://mock.invalid/v1');

  test('따로 켜지 않으면 가짜 응답을 쓰지 않는다', () {
    expect(AppConfig.useMockApi, isFalse);
  });

  test('추천 루틴 24개를 준다', () async {
    final result = await api.get('/routines/catalog');
    expect(result, {'items': hasLength(24)});
  });

  test('루틴 만들기를 받아 준다', () async {
    await expectLater(api.post('/routines', body: {'name': '비타민 챙기기'}), completes);
  });

  test('오늘 고른 결과를 기억한다', () async {
    final api = ApiClient(createMockApi(), baseUrl: 'https://mock.invalid/v1');
    await api.put('/checkins/2026-11-26/routines/mock-meditation', body: {'status': 'done'});
    final result = await api.get('/routines');
    expect(result, containsPair('serviceDate', matches(r'^\d{4}-\d{2}-\d{2}$')));
    expect(
      result,
      containsPair(
        'items',
        contains(allOf(containsPair('name', '명상'), containsPair('todayStatus', 'done'))),
      ),
    );
  });

  test('준비하지 않은 API는 오류로 알린다', () async {
    await expectLater(
      api.post('/routines/catalog'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'NOT_FOUND')),
    );
  });
}
