import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/final_consonant.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_choice.dart';
import 'package:wellow_app/features/routine/data/today_routines.dart';

/// F3-01a 결과 고르기 시트를 연다. 고르면 바로 닫히고, 그냥 닫으면 null을 준다.
Future<RoutineResult?> showRoutineResultSheet(BuildContext context, TodayRoutine routine) =>
    showModalBottomSheet<RoutineResult>(
      context: context,
      // 탭 바까지 덮는다.
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WellowColors.surface,
      barrierColor: WellowColors.labelStrong.withValues(alpha: 0.4),
      barrierLabel: AppLocalizations.of(context).commonClose,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => RoutineResultSheet(routine: routine),
    );

class RoutineResultSheet extends StatelessWidget {
  const RoutineResultSheet({required this.routine, super.key});

  final TodayRoutine routine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = routine.name;
    final goal = routine.goalLabel;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        WellowSpacing.s20,
        // Figma는 10. 간격 토큰에 없어 8을 쓴다.
        WellowSpacing.s8,
        WellowSpacing.s20,
        WellowSpacing.s24 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: SizedBox(
              width: 36,
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WellowColors.onSurfaceContainerMid,
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
              ),
            ),
          ),
          const SizedBox(height: WellowSpacing.s24),
          Semantics(
            header: true,
            child: Text(
              l10n.routineResultTitle(name, '${endsWithFinalConsonant(name)}'),
              style: WellowTextStyles.t3,
            ),
          ),
          if (goal != null) ...[
            const SizedBox(height: WellowSpacing.s8),
            Text(
              l10n.routineResultGoal(goal),
              style: WellowTextStyles.b8.copyWith(color: WellowColors.onSurfaceContainerHighest),
            ),
          ],
          const SizedBox(height: WellowSpacing.s24),
          for (final result in RoutineResult.values) ...[
            if (result != RoutineResult.values.first) const SizedBox(height: WellowSpacing.s8),
            WellowChoice(
              title: switch (result) {
                RoutineResult.done => l10n.routineResultDone,
                RoutineResult.partial => l10n.routineResultPartial,
                RoutineResult.missed => l10n.routineResultMissed,
                RoutineResult.planned => l10n.routineResultPlanned,
              },
              subtitle: switch (result) {
                RoutineResult.done =>
                  goal == null
                      ? l10n.routineResultDoneCheckBody
                      : l10n.routineResultDoneBody(goal, '${endsWithFinalConsonant(goal)}'),
                RoutineResult.partial =>
                  goal == null ? l10n.routineResultPartialCheckBody : l10n.routineResultPartialBody,
                RoutineResult.missed => l10n.routineResultMissedBody(
                  name,
                  '${endsWithFinalConsonant(name)}',
                ),
                RoutineResult.planned => l10n.routineResultPlannedBody,
              },
              type: WellowChoiceType.radio,
              isSelected: routine.result == result,
              onTap: () => Navigator.pop(context, result),
            ),
          ],
        ],
      ),
    );
  }
}
