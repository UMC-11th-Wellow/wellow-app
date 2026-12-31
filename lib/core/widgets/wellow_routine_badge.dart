import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// 하루 기록에서 루틴을 어떻게 했는지. Figma `Wellow / Routine Badge`의 세 상태.
enum WellowRoutineBadgeStatus {
  done(WellowColors.badgeDoneBg, WellowColors.badgeDoneFg),
  partial(WellowColors.badgePartialBg, WellowColors.badgePartialFg),

  /// 아직 기록하지 않음. 눌러서 기록할 수 있다는 뜻으로 `›`를 붙인다.
  unconfirmed(WellowColors.badgeUnconfirmedBg, WellowColors.badgeUnconfirmedFg);

  const WellowRoutineBadgeStatus(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

/// Figma `Wellow / Routine Badge`. 일별 기록에서 완료 여부를 빠르게 구분하는 작은 알약.
class WellowRoutineBadge extends StatelessWidget {
  const WellowRoutineBadge({required this.status, this.onTap, super.key});

  final WellowRoutineBadgeStatus status;

  /// 누르면 할 일. F6-02에서는 "확인 안 됨 ›"을 눌러 그날 기록을 바꾼다(F6-02a).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = switch (status) {
      WellowRoutineBadgeStatus.done => l10n.routineStatusDone,
      WellowRoutineBadgeStatus.partial => l10n.routineStatusPartial,
      WellowRoutineBadgeStatus.unconfirmed => l10n.routineBadgeUnconfirmed,
    };
    final style = WellowTextStyles.b8.copyWith(color: status.foreground);
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: status.background,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
      ),
      child: Padding(
        // Figma는 좌우 10, 위아래 3. 간격 토큰에 없어 가장 가까운 8, 4를 쓴다.
        padding: const EdgeInsets.symmetric(
          horizontal: WellowSpacing.s8,
          vertical: WellowSpacing.s4,
        ),
        child: Text(
          status == WellowRoutineBadgeStatus.unconfirmed ? '$label ›' : label,
          style: style,
        ),
      ),
    );
    return Semantics(
      label: label,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: onTap == null
          ? badge
          // 누를 수 있으면 보이는 배지(높이 28)는 그대로 두고, 누르는 영역만 44×44 이상으로 넓힌다
          // (컨벤션 8절).
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Align(widthFactor: 1, heightFactor: 1, child: badge),
              ),
            ),
    );
  }
}
