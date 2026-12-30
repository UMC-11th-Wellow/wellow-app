import 'package:flutter_test/flutter_test.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

void main() {
  test('서버 응답을 추천 루틴으로 바꾼다', () {
    final routine = CatalogRoutine.fromJson({
      'catalogCode': 'code-1',
      'category': 'relationship',
      'shortName': '친구 안부',
      'unit': 'count',
      'unitLabel': '회',
      'defaultTarget': 2,
    });
    expect(
      (routine?.code, routine?.category, routine?.name),
      ('code-1', RoutineCategory.relationship, '친구 안부'),
    );
    expect(
      (routine?.goal.unit, routine?.goal.target, routine?.goal.unitLabel),
      (RoutineUnit.count, 2, '회'),
    );
  });

  test('앱이 모르는 영역이나 단위의 루틴은 건너뛴다', () {
    const json = {
      'catalogCode': 'c',
      'category': 'body',
      'shortName': '산책',
      'unit': 'time',
      'unitLabel': '분',
      'defaultTarget': 10,
    };
    expect(CatalogRoutine.fromJson(json), isNotNull);
    expect(CatalogRoutine.fromJson({...json, 'category': 'pet'}), isNull);
    expect(CatalogRoutine.fromJson({...json, 'unit': 'distance'}), isNull);
  });

  test('약속한 모양이 아니면 오류로 알린다', () {
    expect(
      () => CatalogRoutine.fromJson({'catalogCode': 1}),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiException.invalidResponse)),
    );
  });
}
