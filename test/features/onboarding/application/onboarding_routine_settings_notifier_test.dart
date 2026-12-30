import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

const walk = CatalogRoutine(
  code: 'walk',
  category: RoutineCategory.body,
  name: '산책',
  goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
);
const stretching = CatalogRoutine(
  code: 'stretching',
  category: RoutineCategory.body,
  name: '스트레칭',
  goal: RoutineGoal(unit: RoutineUnit.time, target: 5, unitLabel: '분'),
);

void main() {
  late ProviderContainer container;
  late List<Object?> bodies;

  /// 이 이름이나 `catalogCode`가 든 요청은 실패한다.
  String? rejected;

  setUp(() {
    bodies = [];
    rejected = null;
    final client = MockClient((request) async {
      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect((request.method, request.url.path), ('POST', '/v1/routines'));
      bodies.add(body);
      final ok = rejected == null || (body['name'] ?? body['catalogCode']) != rejected;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'isSuccess': ok,
            'code': ok ? 'CREATED' : 'SENSITIVE_CONTENT_REJECTED',
            'message': '다른 이름으로 써 주세요.',
            'result': null,
          }),
        ),
        ok ? 201 : 422,
      );
    });
    container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(client, baseUrl: 'https://test.invalid/v1')),
      ],
    );
    addTearDown(container.dispose);
    container.read(onboardingCategoriesProvider.notifier).toggle(RoutineCategory.body);
  });

  OnboardingRoutinesNotifier routines() => container.read(onboardingRoutinesProvider.notifier);
  OnboardingRoutineSettingsNotifier settings() =>
      container.read(onboardingRoutineSettingsProvider.notifier);
  Future<void> save() => container.read(onboardingRoutineSaveProvider.notifier).save();
  OnboardingRoutine routine(String name) =>
      container.read(onboardingRoutinesProvider).firstWhere((routine) => routine.name == name);

  test('추천 루틴은 서버의 기본 목표, 직접 입력한 루틴은 1회, 요일은 매일로 시작한다', () {
    routines()
      ..toggle(walk)
      ..addCustom('비타민');
    final values = container.read(onboardingRoutineSettingsProvider).values.toList();
    expect(values.map((s) => (s.goal.unit, s.goal.target, s.timeSlot)), [
      (RoutineUnit.time, 10, null),
      (RoutineUnit.count, 1, null),
    ]);
    expect(values.map((s) => s.days), everyElement(Weekday.everyday));
  });

  test('루틴을 하나 빼도 남은 루틴에 정한 값은 그대로다', () {
    routines()
      ..toggle(walk)
      ..addCustom('비타민');
    settings().setTimeSlot(routine('비타민'), TimeSlot.night);
    routines().toggle(walk);
    final left = container.read(onboardingRoutineSettingsProvider);
    expect(left.keys.single.name, '비타민');
    expect(left.values.single.timeSlot, TimeSlot.night);
  });

  test('서버 명세의 모양으로 저장한다', () async {
    routines()
      ..toggle(walk)
      ..addCustom('비타민');
    settings()
      ..setTimeSlot(routine('산책'), TimeSlot.morning)
      ..setGoal(
        routine('산책'),
        const RoutineGoal(unit: RoutineUnit.time, target: 20, unitLabel: '분'),
      )
      ..setTimeSlot(routine('비타민'), TimeSlot.any)
      ..setDays(routine('비타민'), {Weekday.monday, Weekday.sunday});
    await save();
    expect(bodies, [
      {'name': '비타민', 'unit': 'count', 'target': 1, 'daysOfWeek': 3, 'timeSlot': 'any'},
      {'catalogCode': 'walk', 'target': 20, 'daysOfWeek': 127, 'timeSlot': 'morning'},
    ]);
  });

  test('체크만 하는 직접 입력 루틴은 목표를 보내지 않는다', () async {
    routines().addCustom('비타민');
    settings()
      ..setTimeSlot(routine('비타민'), TimeSlot.morning)
      ..setGoal(routine('비타민'), const RoutineGoal(unit: RoutineUnit.check, target: 1));
    await save();
    expect(bodies, [
      {'name': '비타민', 'unit': 'check', 'daysOfWeek': 127, 'timeSlot': 'morning'},
    ]);
  });

  test('하나만 실패해 다시 저장하면 실패한 루틴만 보낸다', () async {
    routines()
      ..addCustom('비타민')
      ..addCustom('거절될 이름');
    rejected = '거절될 이름';
    await expectLater(save(), throwsA(isA<ApiException>()));
    expect(container.read(onboardingRoutineSaveProvider), isFalse);
    expect(bodies, hasLength(2));

    rejected = null;
    await save();
    expect(bodies.skip(2), [containsPair('name', '거절될 이름')]);
  });

  test('저장된 추천 루틴을 풀었다가 다시 골라도 또 만들지 않는다', () async {
    routines()
      ..toggle(walk)
      ..toggle(stretching);
    rejected = 'stretching';
    await expectLater(save(), throwsA(isA<ApiException>()));
    expect(bodies, hasLength(2));

    rejected = null;
    routines()
      ..toggle(walk)
      ..toggle(walk);
    await save();
    expect(bodies.skip(2), [containsPair('catalogCode', 'stretching')]);
  });

  test('저장하는 중에 다시 눌러도 한 번만 보낸다', () async {
    routines().addCustom('비타민');
    await Future.wait([save(), save()]);
    expect(bodies, hasLength(1));
  });

  test('요일 묶음은 서버의 비트 값과 같다', () {
    expect([Weekday.everyday, Weekday.weekdays, Weekday.weekend].map(Weekday.toMask), [
      127,
      62,
      65,
    ]);
  });

  test('바퀴의 간격에 없는 기본 목표도 고를 수 있다', () {
    const goal = RoutineGoal(unit: RoutineUnit.time, target: 7);
    expect(goal.choices.take(4), [5, 7, 10, 15]);
    expect(goal.choices.last, 120);
  });
}
