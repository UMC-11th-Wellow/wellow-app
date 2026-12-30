import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_sheet_header.dart';
import 'package:wellow_app/features/onboarding/data/routine_goal.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_goal_wheel.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_sheet.dart';
import 'package:wellow_app/features/onboarding/presentation/routine_setting_label.dart';

/// F1-08e 하루 목표 시트. [canChangeUnit]이면(직접 입력한 루틴) 시간·횟수·체크도 고른다(F1-08f).
class OnboardingGoalSheet extends StatefulWidget {
  const OnboardingGoalSheet({required this.initialGoal, required this.canChangeUnit, super.key});

  final RoutineGoal initialGoal;
  final bool canChangeUnit;

  @override
  State<OnboardingGoalSheet> createState() => _OnboardingGoalSheetState();
}

class _OnboardingGoalSheetState extends State<OnboardingGoalSheet> {
  // 방식을 바꿨다가 돌아와도 고른 값이 남게 방식마다 기억한다. 시간의 처음 값(15분)은 Figma F1-08f다.
  // 처음 값에 widget이 필요해 late로 만든다.
  late final _goals = {
    RoutineUnit.time: const RoutineGoal(unit: RoutineUnit.time, target: 15),
    RoutineUnit.count: const RoutineGoal(unit: RoutineUnit.count, target: 1),
    RoutineUnit.check: const RoutineGoal(unit: RoutineUnit.check, target: 1),
    widget.initialGoal.unit: widget.initialGoal,
  };
  late RoutineUnit _unit = widget.initialGoal.unit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final goal = _goals[_unit] ?? widget.initialGoal;
    return OnboardingPickerSheet(
      header: WellowSheetHeader(
        title: l10n.onboardingSettingGoal,
        onClose: () => Navigator.pop(context),
      ),
      // 바퀴를 돌려도 시트를 다시 그리지 않으므로, 누르는 순간의 값을 읽는다.
      onConfirm: () => Navigator.pop(context, _goals[_unit]),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          WellowSpacing.s20,
          WellowSpacing.s12,
          WellowSpacing.s20,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: WellowSpacing.s16,
          children: [
            if (widget.canChangeUnit)
              _UnitTabs(selected: _unit, onSelected: (unit) => setState(() => _unit = unit)),
            if (_unit == RoutineUnit.check)
              const _CheckOnly()
            else
              OnboardingGoalWheel(
                // 방식이 바뀌면 바퀴를 새로 만들어 그 방식의 값에서 시작한다.
                key: ValueKey(_unit),
                semanticLabel: l10n.onboardingSettingGoal,
                values: goal.choices,
                initialValue: goal.target,
                unitLabel: routineUnitLabel(l10n, goal),
                onChanged: (target) => _goals[_unit] = goal.withTarget(target),
              ),
          ],
        ),
      ),
    );
  }
}

class _UnitTabs extends StatelessWidget {
  const _UnitTabs({required this.selected, required this.onSelected});

  final RoutineUnit selected;
  final ValueChanged<RoutineUnit> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WellowColors.surfaceLow,
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s4),
        child: Row(
          children: [
            for (final (unit, label) in [
              (RoutineUnit.time, l10n.routineGoalTime),
              (RoutineUnit.count, l10n.routineGoalCount),
              (RoutineUnit.check, l10n.routineGoalCheck),
            ])
              Expanded(
                child: _UnitTab(
                  label: label,
                  isSelected: unit == selected,
                  onTap: () => onSelected(unit),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _UnitTab extends StatelessWidget {
  const _UnitTab({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        // 보이는 흰 칸은 40이고, 누르는 영역은 위아래 여백까지 48이다.
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s4),
          child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? WellowColors.surface : null,
              borderRadius: const BorderRadius.all(Radius.circular(11)),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: WellowTextStyles.t7.copyWith(
                color: isSelected ? WellowColors.onSurface : WellowColors.onSurfaceContainerHighest,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckOnly extends StatelessWidget {
  const _CheckOnly();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s8),
      child: Column(
        children: [
          SvgPicture.asset('assets/icons/ic_goal_check.svg', width: 32, height: 32),
          const SizedBox(height: WellowSpacing.s12),
          Text(
            l10n.onboardingSettingCheckTitle,
            textAlign: TextAlign.center,
            style: WellowTextStyles.t6,
          ),
          const SizedBox(height: WellowSpacing.s4),
          Text(
            l10n.onboardingSettingCheckBody,
            textAlign: TextAlign.center,
            style: WellowTextStyles.b8.copyWith(color: WellowColors.onSurfaceContainerHighest),
          ),
        ],
      ),
    );
  }
}
