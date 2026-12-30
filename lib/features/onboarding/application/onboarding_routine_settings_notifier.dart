import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routines_notifier.dart';
import 'package:wellow_app/features/onboarding/data/routine_goal.dart';
import 'package:wellow_app/features/onboarding/data/routine_schedule.dart';

/// 루틴 하나를 얼마나, 언제, 어떤 요일에 할지.
class OnboardingRoutineSetting {
  const OnboardingRoutineSetting({required this.goal, this.timeSlot, this.days = Weekday.everyday});

  final RoutineGoal goal;

  /// 아직 고르지 않았으면 null이다.
  final TimeSlot? timeSlot;
  final Set<Weekday> days;

  OnboardingRoutineSetting copyWith({RoutineGoal? goal, TimeSlot? timeSlot, Set<Weekday>? days}) =>
      OnboardingRoutineSetting(
        goal: goal ?? this.goal,
        timeSlot: timeSlot ?? this.timeSlot,
        days: days ?? this.days,
      );
}

/// 고른 루틴마다 정한 값. 온보딩 동안만 기억하고, 고른 루틴에서 빠지면 함께 지운다.
final onboardingRoutineSettingsProvider =
    NotifierProvider<
      OnboardingRoutineSettingsNotifier,
      Map<OnboardingRoutine, OnboardingRoutineSetting>
    >(OnboardingRoutineSettingsNotifier.new);

class OnboardingRoutineSettingsNotifier
    extends Notifier<Map<OnboardingRoutine, OnboardingRoutineSetting>> {
  @override
  Map<OnboardingRoutine, OnboardingRoutineSetting> build() {
    final previous = stateOrNull ?? const {};
    return {
      for (final routine in ref.watch(onboardingRoutinesProvider))
        routine:
            previous[routine] ??
            OnboardingRoutineSetting(
              goal: switch (routine) {
                OnboardingCatalogRoutine(:final routine) => routine.goal,
                OnboardingCustomRoutine() => RoutineGoal.initialCustom,
              },
            ),
    };
  }

  void setGoal(OnboardingRoutine routine, RoutineGoal goal) =>
      _change(routine, (setting) => setting.copyWith(goal: goal));

  void setTimeSlot(OnboardingRoutine routine, TimeSlot timeSlot) =>
      _change(routine, (setting) => setting.copyWith(timeSlot: timeSlot));

  void setDays(OnboardingRoutine routine, Set<Weekday> days) =>
      _change(routine, (setting) => setting.copyWith(days: days));

  void _change(
    OnboardingRoutine routine,
    OnboardingRoutineSetting Function(OnboardingRoutineSetting) change,
  ) {
    if (state[routine] case final setting?) state = {...state, routine: change(setting)};
  }
}

/// 고른 루틴을 서버에 저장한다. 값은 저장하는 중인지다.
final onboardingRoutineSaveProvider = NotifierProvider<OnboardingRoutineSaveNotifier, bool>(
  OnboardingRoutineSaveNotifier.new,
);

class OnboardingRoutineSaveNotifier extends Notifier<bool> {
  /// 서버가 이미 만든 루틴. 둘 중 하나만 실패해 다시 저장할 때 또 만들지 않는다.
  /// 추천 루틴은 풀었다가 다시 고르면 새 객체가 되므로 코드로, 이름이 같을 수 있는 직접 입력
  /// 루틴은 객체로 구분한다.
  final _saved = <Object>{};

  Object _key(OnboardingRoutine routine) => switch (routine) {
    OnboardingCatalogRoutine(:final routine) => routine.code,
    OnboardingCustomRoutine() => routine,
  };

  @override
  bool build() => false;

  /// 모두 저장하면 끝나고, 실패하면 `ApiException`을 던진다. 이미 저장하는 중이면 바로 끝난다.
  Future<void> save() async {
    if (state) return;
    final api = ref.read(apiClientProvider);
    final settings = ref.read(onboardingRoutineSettingsProvider);
    // 직접 쓴 이름은 서버가 거절할 수 있다. 추천 루틴만 먼저 저장된 채로 돌아가 고치게 되지 않도록
    // 직접 입력한 루틴부터 보낸다.
    final routines = [
      ...settings.keys.whereType<OnboardingCustomRoutine>(),
      ...settings.keys.whereType<OnboardingCatalogRoutine>(),
    ];
    state = true;
    try {
      for (final routine in routines) {
        final setting = settings[routine];
        if (setting == null || _saved.contains(_key(routine))) continue;
        await api.post('/routines', body: _body(routine, setting));
        _saved.add(_key(routine));
      }
    } finally {
      if (ref.mounted) state = false;
    }
  }

  Map<String, Object?> _body(OnboardingRoutine routine, OnboardingRoutineSetting setting) => {
    ...switch (routine) {
      OnboardingCatalogRoutine(:final routine) => {
        'catalogCode': routine.code,
        'target': setting.goal.target,
      },
      OnboardingCustomRoutine(:final name) => {
        'name': name,
        'unit': setting.goal.unit.name,
        if (setting.goal.unit != RoutineUnit.check) 'target': setting.goal.target,
      },
    },
    'daysOfWeek': Weekday.toMask(setting.days),
    'timeSlot': setting.timeSlot?.name,
  };
}
