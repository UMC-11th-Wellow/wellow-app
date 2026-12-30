import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_choice.dart';
import 'package:wellow_app/core/widgets/wellow_sheet_header.dart';
import 'package:wellow_app/features/onboarding/data/routine_schedule.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_sheet.dart';
import 'package:wellow_app/features/onboarding/presentation/routine_setting_label.dart';

/// 시간대 시트. Figma에 이 시트가 따로 없어 F1-08에 숨어 있는 시간대 칩을 시트에 담았다.
/// F1-08d는 오전·오후 시각을 고르지만 서버가 받는 값은 아침·점심·저녁·밤·상관없어요다.
class OnboardingTimeSlotSheet extends StatefulWidget {
  const OnboardingTimeSlotSheet({required this.initialSlot, super.key});

  final TimeSlot? initialSlot;

  @override
  State<OnboardingTimeSlotSheet> createState() => _OnboardingTimeSlotSheetState();
}

class _OnboardingTimeSlotSheetState extends State<OnboardingTimeSlotSheet> {
  // 처음 값에 widget이 필요해 late로 만든다.
  late TimeSlot? _slot = widget.initialSlot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OnboardingPickerSheet(
      header: WellowSheetHeader(
        title: l10n.onboardingSettingTimeSlot,
        onClose: () => Navigator.pop(context),
      ),
      onConfirm: _slot == null ? null : () => Navigator.pop(context, _slot),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WellowSpacing.s20,
          vertical: WellowSpacing.s12,
        ),
        child: Wrap(
          spacing: WellowSpacing.s8,
          runSpacing: WellowSpacing.s8,
          children: [
            for (final slot in TimeSlot.values)
              _TimeSlotChip(
                label: timeSlotLabel(l10n, slot),
                isSelected: slot == _slot,
                onTap: () => setState(() => _slot = slot),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimeSlotChip extends StatelessWidget {
  const _TimeSlotChip({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(22));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        // 고른 칩의 모양은 Figma에 없어 요일 버튼(F1-08c)과 같게 했다.
        color: isSelected ? WellowColors.primary : WellowColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: BorderSide(
            color: isSelected ? WellowColors.primary : WellowColors.onSurfaceContainerMid,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WellowSpacing.s12,
                vertical: WellowSpacing.s8,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: WellowTextStyles.t6.copyWith(
                    color: isSelected ? WellowColors.onPrimary : WellowColors.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// F1-08b·F1-08c 요일 시트.
class OnboardingRepeatDaysSheet extends StatefulWidget {
  const OnboardingRepeatDaysSheet({required this.initialDays, super.key});

  final Set<Weekday> initialDays;

  @override
  State<OnboardingRepeatDaysSheet> createState() => _OnboardingRepeatDaysSheetState();
}

class _OnboardingRepeatDaysSheetState extends State<OnboardingRepeatDaysSheet> {
  // 처음 값에 widget이 필요해 late로 만든다.
  late Set<Weekday> _days = widget.initialDays;
  late bool _isCustom = !const {127, 62, 65}.contains(Weekday.toMask(widget.initialDays));

  void _selectPreset(Set<Weekday> days) => setState(() {
    _days = days;
    _isCustom = false;
  });

  void _selectCustom() {
    if (_isCustom) return;
    setState(() {
      _days = const {};
      _isCustom = true;
    });
  }

  void _toggle(Weekday day) => setState(() {
    _days = _days.contains(day) ? ({..._days}..remove(day)) : {..._days, day};
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OnboardingPickerSheet(
      header: Padding(
        padding: const EdgeInsets.fromLTRB(
          WellowSpacing.s20,
          WellowSpacing.s8,
          WellowSpacing.s20,
          WellowSpacing.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WellowColors.onSurfaceContainerMid,
                  borderRadius: BorderRadius.all(Radius.circular(22)),
                ),
                child: SizedBox(width: 36, height: 4),
              ),
            ),
            const SizedBox(height: WellowSpacing.s24),
            Semantics(
              header: true,
              child: Text(l10n.onboardingSettingDaysTitle, style: WellowTextStyles.t3),
            ),
          ],
        ),
      ),
      onConfirm: _days.isEmpty ? null : () => Navigator.pop(context, _days),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: WellowSpacing.s4,
              children: [
                for (final (days, title, subtitle) in [
                  (Weekday.everyday, l10n.repeatEveryday, l10n.repeatEverydayDetail),
                  (Weekday.weekdays, l10n.repeatWeekdays, l10n.repeatWeekdaysDetail),
                  (Weekday.weekend, l10n.repeatWeekend, l10n.repeatWeekendDetail),
                ])
                  WellowChoice(
                    title: title,
                    subtitle: subtitle,
                    type: WellowChoiceType.radio,
                    isSelected: !_isCustom && Weekday.toMask(days) == Weekday.toMask(_days),
                    onTap: () => _selectPreset(days),
                  ),
                WellowChoice(
                  title: l10n.repeatCustom,
                  subtitle: _isCustom && _days.isNotEmpty
                      ? weekdayListLabel(l10n, _days)
                      : l10n.repeatCustomDetail,
                  type: WellowChoiceType.radio,
                  isSelected: _isCustom,
                  onTap: _selectCustom,
                ),
              ],
            ),
          ),
          if (_isCustom) _DayButtons(selected: _days, onToggle: _toggle),
        ],
      ),
    );
  }
}

class _DayButtons extends StatelessWidget {
  const _DayButtons({required this.selected, required this.onToggle});

  final Set<Weekday> selected;
  final ValueChanged<Weekday> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      // 화면이 320이어도 한 칸이 44보다 넓게 양옆을 4만 띄운다. 360에서는 Figma와 같은 자리에 온다.
      padding: const EdgeInsets.fromLTRB(WellowSpacing.s4, WellowSpacing.s12, WellowSpacing.s4, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 46 * 7),
          child: Row(
            children: [
              for (final day in Weekday.values)
                Expanded(
                  child: _DayButton(
                    label: weekdayLabel(l10n, day),
                    isSelected: selected.contains(day),
                    onTap: () => onToggle(day),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayButton extends StatelessWidget {
  const _DayButton({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? WellowColors.primary : WellowColors.surfaceLow,
                shape: BoxShape.circle,
              ),
              child: Text(
                label,
                // 한 글자라 원 안에 들어가는 만큼만 키운다.
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6),
                style: WellowTextStyles.t7.copyWith(
                  color: isSelected ? WellowColors.surface : WellowColors.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
