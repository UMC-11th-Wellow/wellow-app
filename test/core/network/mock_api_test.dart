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

  test('루틴을 만들고 고치고 지울 수 있다', () async {
    final id = switch (await api.post('/routines', body: {'name': '비타민 챙기기'})) {
      {'id': final String id} => id,
      _ => fail('id가 없다'),
    };
    await expectLater(api.patch('/routines/$id', body: {'timeSlot': 'evening'}), completes);
    await expectLater(api.delete('/routines/$id'), completes);
  });

  test('내 정보 수정을 받아 준다', () async {
    await expectLater(api.patch('/me', body: {'callMinute': 1320}), completes);
  });

  test('고른 결과를 날짜별로 기억한다', () async {
    final api = ApiClient(createMockApi(), baseUrl: 'https://mock.invalid/v1');
    Future<(String, Object?)> fetch() async {
      if (await api.get('/routines') case {
        'serviceDate': final String date,
        'items': final List<Object?> items,
      }) {
        final item = items.whereType<Map<String, Object?>>().firstWhere(
          (item) => item['id'] == 'mock-meditation',
        );
        return (date, item['todayStatus']);
      }
      fail('응답 모양이 다르다');
    }

    final (today, before) = await fetch();
    expect(today, matches(r'^\d{4}-\d{2}-\d{2}$'));
    expect(before, isNull);

    await api.put('/checkins/2000-01-01/routines/mock-meditation', body: {'status': 'done'});
    expect((await fetch()).$2, isNull);

    await api.put('/checkins/$today/routines/mock-meditation', body: {'status': 'done'});
    expect((await fetch()).$2, 'done');
  });

  test('동의 문서를 주고 동의 저장을 받아 준다', () async {
    expect(await api.get('/legal/documents'), {'items': isNotEmpty});
    await expectLater(api.put('/me/consents', body: {'items': <Object?>[]}), completes);
  });

  test('준비하지 않은 API는 오류로 알린다', () async {
    await expectLater(
      api.post('/routines/catalog'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'NOT_FOUND')),
    );
  });
}
