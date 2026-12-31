import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

const walk = CatalogRoutine(
  code: 'walk',
  category: RoutineCategory.body,
  name: '산책',
  goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
);
const water = CatalogRoutine(
  code: 'water',
  category: RoutineCategory.body,
  name: '물 마시기',
  goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
);
const tea = CatalogRoutine(
  code: 'tea',
  category: RoutineCategory.mind,
  name: '차 한 잔',
  goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
);

void main() {
  late ProviderContainer container;
  late OnboardingRoutinesNotifier notifier;

  setUp(() {
    container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(onboardingCategoriesProvider.notifier)
      ..toggle(RoutineCategory.body)
      ..toggle(RoutineCategory.mind);
    notifier = container.read(onboardingRoutinesProvider.notifier);
  });

  List<String> names() => [
    for (final routine in container.read(onboardingRoutinesProvider))
      switch (routine) {
        OnboardingCatalogRoutine(:final routine) => routine.name,
        OnboardingCustomRoutine(:final name) => name,
      },
  ];

  test('추천과 직접 입력을 합쳐 2개까지만 고른다', () {
    notifier
      ..toggle(walk)
      ..addCustom('비타민 챙기기')
      ..toggle(tea)
      ..addCustom('하나 더');
    expect(names(), ['산책', '비타민 챙기기']);

    notifier
      ..toggle(walk)
      ..toggle(tea);
    expect(names(), ['비타민 챙기기', '차 한 잔']);
  });

  test('직접 쓴 이름은 앞뒤 공백을 지우고 16자까지만 저장하며, 비어 있으면 추가하지 않는다', () {
    notifier
      ..addCustom('   ')
      ..addCustom('  아침에 일어나서 비타민 챙기기요 ');
    expect(names(), ['아침에 일어나서 비타민 챙기기']);
  });

  test('이름이 같은 직접 입력 루틴은 누른 것만 지운다', () {
    notifier
      ..addCustom('요가')
      ..addCustom('요가');
    final [first, second] = container.read(onboardingRoutinesProvider);
    notifier.removeCustom(second as OnboardingCustomRoutine);
    expect(container.read(onboardingRoutinesProvider).single, same(first));
  });

  test('영역을 바꾸면 빠진 영역의 추천 루틴만 풀린다', () {
    notifier
      ..toggle(water)
      ..addCustom('요가');
    container.read(onboardingCategoriesProvider.notifier).toggle(RoutineCategory.mind);
    expect(names(), ['물 마시기', '요가']);
    container.read(onboardingCategoriesProvider.notifier).toggle(RoutineCategory.body);
    expect(names(), ['요가']);
  });
}
