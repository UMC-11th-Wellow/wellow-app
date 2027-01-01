import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/features/routine/data/today_routines.dart';

/// Figma F3-01 `체크 원`. 지금 결과를 보여 주고, 누르면 결과를 고른다.
class RoutineCheckButton extends StatelessWidget {
  const RoutineCheckButton({
    required this.name,
    required this.result,
    required this.isNext,
    required this.onTap,
    super.key,
  });

  final String name;
  final RoutineResult? result;

  /// 아직 고르지 않은 루틴 가운데 첫 번째인지. 테두리가 주황이 된다(`now`).
  final bool isNext;

  /// 저장하는 중이면 null.
  final VoidCallback? onTap;

  static const double _tapSize = 44;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: l10n.routineTodayCheck(name),
      value: switch (result) {
        RoutineResult.done => l10n.routineResultDone,
        RoutineResult.partial => l10n.routineTodayPartial,
        RoutineResult.missed => l10n.routineResultMissed,
        RoutineResult.planned || null => l10n.routineResultPlanned,
      },
      excludeSemantics: true,
      onTap: onTap,
      child: InkResponse(
        onTap: onTap,
        radius: _tapSize / 2,
        child: SizedBox.square(
          dimension: _tapSize,
          child: Center(
            child: _Circle(result: result, isNext: isNext),
          ),
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.result, required this.isNext});

  final RoutineResult? result;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final (color, border, child) = switch (result) {
      RoutineResult.done => (
        WellowColors.primary,
        null,
        SvgPicture.asset('assets/icons/ic_check.svg', width: 14, height: 14),
      ),
      RoutineResult.partial => (WellowColors.routineCheckPartialBg, null, const _PartialBar()),
      // 못 했어요는 시안에 원이 따로 없어 빈 원으로 두고, 이름 아래 글자로 알린다.
      RoutineResult.missed || RoutineResult.planned || null => (
        WellowColors.surface,
        Border.all(
          color: isNext ? WellowColors.primary : WellowColors.routineCheckTodo,
          width: 1.5,
        ),
        null,
      ),
    };
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, border: border, shape: BoxShape.circle),
      child: child,
    );
  }
}

/// 반쯤 찬 막대.
class _PartialBar extends StatelessWidget {
  const _PartialBar();

  static const _radius = BorderRadius.all(Radius.circular(3));

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 6,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: WellowColors.primary.withValues(alpha: 0.24),
        borderRadius: _radius,
      ),
      child: const SizedBox(
        width: 7,
        height: 6,
        child: DecoratedBox(
          decoration: BoxDecoration(color: WellowColors.primary, borderRadius: _radius),
        ),
      ),
    );
  }
}
