import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/core/widgets/wellow_progress_bar.dart';
import 'package:wellow_app/core/widgets/wellow_setting_row.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routine_settings_notifier.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routines_notifier.dart';
import 'package:wellow_app/features/onboarding/data/routine_goal.dart';
import 'package:wellow_app/features/onboarding/data/routine_schedule.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_goal_sheet.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_routine_tile.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_schedule_sheets.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_sheet.dart';
import 'package:wellow_app/features/onboarding/presentation/routine_setting_label.dart';

/// F1-08 루틴 설정. 고른 루틴마다 한 화면씩 하루 목표, 시간대, 반복 요일을 정한다.
/// 마지막 루틴에서 "다음"을 누르면 모두 저장하고 [onDone]을 부른다.
class OnboardingRoutineSettingScreen extends ConsumerWidget {
  const OnboardingRoutineSettingScreen({
    required this.index,
    required this.onBack,
    required this.onNext,
    required this.onDone,
    super.key,
  });

  /// 고른 루틴 가운데 몇 번째인지(0부터).
  final int index;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onDone;

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    // 버튼이 꺼지기 전에 두 번 눌리면 저장이 끝나지 않았는데 넘어갈 수 있다.
    if (ref.read(onboardingRoutineSaveProvider)) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    try {
      await ref.read(onboardingRoutineSaveProvider.notifier).save();
      if (context.mounted) onDone();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final routines = ref.watch(onboardingRoutinesProvider);
    final routine = routines.elementAtOrNull(index);
    final setting = ref.watch(onboardingRoutineSettingsProvider)[routine];
    // 이 화면이 닫히는 사이에 루틴이 빠질 수 있다.
    if (routine == null || setting == null) return const Scaffold();

    final isSaving = ref.watch(onboardingRoutineSaveProvider);
    final isLast = index == routines.length - 1;
    return PopScope(
      // 저장하는 중에 돌아가 값을 바꾸면 저장한 값과 달라지므로 끝날 때까지 막는다.
      canPop: !isSaving,
      child: Scaffold(
        appBar: WellowHeader(
          onBack: () {
            if (!isSaving) onBack();
          },
        ),
        body: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(
                WellowSpacing.s20,
                WellowSpacing.s4,
                WellowSpacing.s20,
                0,
              ),
              child: WellowProgressBar(value: 1 / 2),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  WellowSpacing.s20,
                  WellowSpacing.s20,
                  WellowSpacing.s20,
                  WellowSpacing.s16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: WellowSpacing.s24,
                  children: [
                    _Title(routine: routine),
                    IgnorePointer(
                      ignoring: isSaving,
                      child: _SettingRows(routine: routine, setting: setting),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: WellowBottomAction(
          child: WellowButton(
            label: isSaving ? l10n.onboardingSettingSaving : l10n.commonNext,
            // 시간대를 고르기 전에는 Figma F1-08처럼 Muted 모양으로 꺼 둔다.
            variant: setting.timeSlot == null || isSaving
                ? WellowButtonVariant.muted
                : WellowButtonVariant.primary,
            onPressed: setting.timeSlot == null || isSaving
                ? null
                : isLast
                ? () => _save(context, ref)
                : onNext,
          ),
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.routine});

  final OnboardingRoutine routine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = routine.name;
    final icon = switch (routine) {
      OnboardingCatalogRoutine(:final routine) => OnboardingRoutineTile.icons[routine.code],
      OnboardingCustomRoutine() => null,
    };
    return Row(
      spacing: WellowSpacing.s12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: WellowSpacing.s8,
            children: [
              Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: name,
                        style: const TextStyle(color: WellowColors.primary),
                      ),
                      // 직접 쓴 이름은 영어나 이모지로 끝날 수 있어 은/는 없이 줄을 바꾼다(Figma F1-08a 2/2).
                      TextSpan(
                        text: routine is OnboardingCustomRoutine
                            ? '\n${l10n.onboardingSettingTitle}'
                            : l10n.onboardingSettingTitleTopic('${_endsWithConsonant(name)}'),
                      ),
                    ],
                  ),
                  style: WellowTextStyles.t3,
                ),
              ),
              Text(
                l10n.onboardingSettingSubtitle,
                style: WellowTextStyles.b7.copyWith(color: WellowColors.onSurfaceContainerHighest),
              ),
            ],
          ),
        ),
        // 직접 입력한 루틴은 정해진 아이콘이 없어 넣지 않는다.
        if (icon != null)
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: WellowColors.peach, shape: BoxShape.circle),
            child: SvgPicture.asset('assets/icons/ic_routine_$icon.svg', width: 32, height: 32),
          ),
      ],
    );
  }

  /// 한글이 받침으로 끝나는지. 끝나면 "은", 아니면 "는"을 붙인다.
  static bool _endsWithConsonant(String name) {
    if (name.isEmpty) return false;
    final code = name.codeUnitAt(name.length - 1);
    return code >= 0xAC00 && code <= 0xD7A3 && (code - 0xAC00) % 28 != 0;
  }
}

class _SettingRows extends ConsumerWidget {
  const _SettingRows({required this.routine, required this.setting});

  final OnboardingRoutine routine;
  final OnboardingRoutineSetting setting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(onboardingRoutineSettingsProvider.notifier);
    final timeSlot = setting.timeSlot;
    final isCustom = routine is OnboardingCustomRoutine;
    return Column(
      spacing: WellowSpacing.s8,
      children: [
        // 추천 루틴 가운데 체크만 하는 루틴은 목표를 보이지 않는다(서버 명세).
        if (isCustom || !setting.goal.unit.isFixed)
          WellowSettingRow(
            title: l10n.onboardingSettingGoal,
            value: routineGoalLabel(l10n, setting.goal),
            onTap: () async {
              final goal = await showOnboardingSheet<RoutineGoal>(
                context,
                builder: (_) =>
                    OnboardingGoalSheet(initialGoal: setting.goal, canChangeUnit: isCustom),
              );
              if (goal != null) notifier.setGoal(routine, goal);
            },
          ),
        WellowSettingRow(
          title: l10n.onboardingSettingTimeSlot,
          value: timeSlot == null
              ? l10n.onboardingSettingUnselected
              : timeSlotLabel(l10n, timeSlot),
          onTap: () async {
            final slot = await showOnboardingSheet<TimeSlot>(
              context,
              builder: (_) => OnboardingTimeSlotSheet(initialSlot: timeSlot),
            );
            if (slot != null) notifier.setTimeSlot(routine, slot);
          },
        ),
        WellowSettingRow(
          title: l10n.onboardingSettingDays,
          value: repeatDaysLabel(l10n, setting.days),
          onTap: () async {
            final days = await showOnboardingSheet<Set<Weekday>>(
              context,
              builder: (_) => OnboardingRepeatDaysSheet(initialDays: setting.days),
            );
            if (days != null) notifier.setDays(routine, days);
          },
        ),
      ],
    );
  }
}
