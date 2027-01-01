import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_routine_icons.dart';
import 'package:wellow_app/features/routine/data/today_routines.dart';
import 'package:wellow_app/features/routine/presentation/routine_check_button.dart';

/// Figma F3-01 `루틴 카드`. 아이콘, 이름과 목표, 결과를 고르는 원이 한 줄에 있다.
class RoutineTodayTile extends StatelessWidget {
  const RoutineTodayTile({
    required this.routine,
    required this.isNext,
    required this.onCheck,
    super.key,
  });

  final TodayRoutine routine;
  final bool isNext;

  /// 저장하는 중이면 null.
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) {
    final isDone = routine.result == RoutineResult.done;
    final detail = _detail(AppLocalizations.of(context));
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: Row(
        children: [
          _IconTile(routine: routine),
          const SizedBox(width: WellowSpacing.s12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: WellowSpacing.s4,
              children: [
                Text(
                  [routine.name, ?routine.goalLabel].join(' '),
                  style: WellowTextStyles.t6.copyWith(
                    color: isDone ? WellowColors.onSurfaceContainerHighest : null,
                  ),
                ),
                if (detail case (final text, final color))
                  Text(text, style: WellowTextStyles.b7.copyWith(color: color)),
              ],
            ),
          ),
          const SizedBox(width: WellowSpacing.s12),
          RoutineCheckButton(
            name: routine.name,
            result: routine.result,
            isNext: isNext,
            onTap: onCheck,
          ),
        ],
      ),
    );
  }

  /// 이름 아래의 글. 결과가 정해졌으면 결과를, 아니면 목표를 조정하는 중이라는 안내를 보여 준다.
  (String, Color)? _detail(AppLocalizations l10n) => switch (routine.result) {
    RoutineResult.done => null,
    RoutineResult.partial => (l10n.routineTodayPartial, WellowColors.primary),
    RoutineResult.missed => (l10n.routineResultMissed, WellowColors.onSurfaceContainerHighest),
    RoutineResult.planned || null => switch (routine.adjustmentLabel) {
      final label? => (label, WellowColors.onSurfaceContainerHighest),
      null => null,
    },
  };
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.routine});

  final TodayRoutine routine;

  static const _categories = {'body', 'mind', 'sleep', 'relationship', 'hobby', 'space'};

  @override
  Widget build(BuildContext context) {
    // 직접 만든 루틴은 정해진 아이콘이 없어 영역 아이콘을 쓰고, 영역도 없으면 바탕만 둔다.
    final icon =
        WellowRoutineIcons.asset(routine.catalogCode) ??
        (_categories.contains(routine.category)
            ? 'assets/icons/ic_category_${routine.category}.svg'
            : null);
    return Opacity(
      opacity: routine.result == RoutineResult.done ? 0.6 : 1,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: WellowColors.routineIconBg,
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        child: icon == null ? null : SvgPicture.asset(icon, width: 80 / 3, height: 80 / 3),
      ),
    );
  }
}
