import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/features/onboarding/data/routine_goal.dart';
import 'package:wellow_app/features/onboarding/data/routine_schedule.dart';

String routineUnitLabel(AppLocalizations l10n, RoutineGoal goal) =>
    goal.unitLabel ??
    switch (goal.unit) {
      RoutineUnit.time => l10n.routineUnitMinute,
      RoutineUnit.count || RoutineUnit.amount || RoutineUnit.start => l10n.routineUnitTimes,
      RoutineUnit.check => '',
    };

String routineGoalLabel(AppLocalizations l10n, RoutineGoal goal) => goal.unit == RoutineUnit.check
    ? l10n.routineGoalCheck
    : '${goal.target}${routineUnitLabel(l10n, goal)}';

String timeSlotLabel(AppLocalizations l10n, TimeSlot slot) => switch (slot) {
  TimeSlot.morning => l10n.timeSlotMorning,
  TimeSlot.afternoon => l10n.timeSlotAfternoon,
  TimeSlot.evening => l10n.timeSlotEvening,
  TimeSlot.night => l10n.timeSlotNight,
  TimeSlot.any => l10n.timeSlotAny,
};

String weekdayLabel(AppLocalizations l10n, Weekday day) => switch (day) {
  Weekday.monday => l10n.weekdayMonday,
  Weekday.tuesday => l10n.weekdayTuesday,
  Weekday.wednesday => l10n.weekdayWednesday,
  Weekday.thursday => l10n.weekdayThursday,
  Weekday.friday => l10n.weekdayFriday,
  Weekday.saturday => l10n.weekdaySaturday,
  Weekday.sunday => l10n.weekdaySunday,
};

/// `월, 수, 금`
String weekdayListLabel(AppLocalizations l10n, Set<Weekday> days) => [
  for (final day in Weekday.values)
    if (days.contains(day)) weekdayLabel(l10n, day),
].join(', ');

/// 매일·평일·주말은 줄여서, 그 밖에는 요일을 늘어놓는다.
String repeatDaysLabel(AppLocalizations l10n, Set<Weekday> days) => switch (Weekday.toMask(days)) {
  127 => l10n.repeatEveryday,
  62 => l10n.repeatWeekdays,
  65 => l10n.repeatWeekend,
  _ => weekdayListLabel(l10n, days),
};
