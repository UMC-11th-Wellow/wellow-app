import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/api_exception.dart';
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

/// 서버의 루틴 id와 마지막으로 보낸 값.
typedef _SavedRoutine = ({String id, Map<String, Object?> body});

/// 고른 루틴을 서버에 저장한다. 값은 저장하는 중인지다.
final onboardingRoutineSaveProvider = NotifierProvider<OnboardingRoutineSaveNotifier, bool>(
  OnboardingRoutineSaveNotifier.new,
);

class OnboardingRoutineSaveNotifier extends Notifier<bool> {
  /// 서버가 이미 만든 루틴과 그때 보낸 값. 하나만 실패했거나 돌아가서 고친 뒤 다시 저장할 때
  /// 또 만들지 않고 달라진 것만 보낸다.
  /// 추천 루틴은 풀었다가 다시 고르면 새 객체가 되므로 코드로, 이름이 같을 수 있는 직접 입력
  /// 루틴은 객체로 구분한다.
  var _saved = <Object, _SavedRoutine>{};

  Object _key(OnboardingRoutine routine) => switch (routine) {
    OnboardingCatalogRoutine(:final routine) => routine.code,
    OnboardingCustomRoutine() => routine,
  };

  @override
  bool build() {
    _saved = {};
    return false;
  }

  /// 서버의 루틴을 지금 고른 것과 같게 만든다. 뺀 루틴은 지우고, 바꾼 값은 수정하고, 새 루틴은 만든다.
  /// 모두 저장하면 끝나고, 실패하면 `ApiException`을 던진다. 이미 저장하는 중이면 바로 끝난다.
  Future<void> save() async {
    if (state) return;
    // 저장하는 동안 다른 계정으로 로그인하면 새 기록에 섞이지 않게 한다.
    final savedRoutines = _saved;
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
      final bodies = {
        for (final routine in routines)
          if (settings[routine] case final setting?) _key(routine): _body(routine, setting),
      };
      for (final MapEntry(:key, value: saved) in savedRoutines.entries.toList()) {
        final body = bodies[key];
        // 단위는 만든 뒤 바꿀 수 없어 지우고 아래에서 다시 만든다.
        if (body != null && body['unit'] == saved.body['unit']) continue;
        try {
          await api.delete('/routines/${saved.id}');
        } on ApiException catch (error) {
          // 지웠지만 답을 받지 못해 다시 보낸 경우다. 이미 없으면 지운 것으로 본다.
          if (error.status != 404) rethrow;
        }
        savedRoutines.remove(key);
      }
      for (final MapEntry(:key, value: body) in bodies.entries) {
        final saved = savedRoutines[key];
        if (saved == null) {
          savedRoutines[key] = (id: _idOf(await api.post('/routines', body: body)), body: body);
          continue;
        }
        final changes = {
          for (final MapEntry(:key, :value) in body.entries)
            if (value != saved.body[key]) key: value,
        };
        if (changes.isEmpty) continue;
        await api.patch('/routines/${saved.id}', body: changes);
        savedRoutines[key] = (id: saved.id, body: body);
      }
    } finally {
      if (ref.mounted) state = false;
    }
  }

  String _idOf(Object? created) {
    if (created case {'id': final String id}) return id;
    throw const ApiException(ApiException.invalidResponse);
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
