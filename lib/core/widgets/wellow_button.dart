import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// Figma `Wellow V2 / Action Button`의 종류.
enum WellowButtonVariant {
  /// 주황 버튼(`Brand`). 화면에서 가장 중요한 행동.
  primary(WellowColors.primary, WellowColors.onPrimary),

  /// 회색 바탕에 흰 글자(`Muted`).
  muted(WellowColors.onSurfaceLowest, WellowColors.onPrimary),

  /// 옅은 회색 바탕에 검은 글자(`Secondary`).
  secondary(WellowColors.bgNeutralWeak, WellowColors.fgNeutral),

  /// 빨간 버튼(`Danger`). 삭제처럼 되돌릴 수 없는 행동.
  danger(WellowColors.bgCriticalSolid, WellowColors.fgOnCriticalSolid);

  const WellowButtonVariant(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

/// 너비를 꽉 채우는 높이 52의 버튼. [onPressed]가 null이면 `Disabled` 모양이 된다.
/// 단 [WellowButtonVariant.muted]는 못 누를 때도 `Muted` 모양 그대로다
/// (F1-08처럼 아직 고르지 않아 못 누르는 "다음" 버튼).
class WellowButton extends StatelessWidget {
  const WellowButton({
    required this.label,
    required this.onPressed,
    this.variant = WellowButtonVariant.primary,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final WellowButtonVariant variant;

  static const double minHeight = 52;
  static const _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;
    final looksEnabled = isEnabled || variant == WellowButtonVariant.muted;
    return Semantics(
      button: true,
      enabled: isEnabled,
      child: Material(
        color: looksEnabled ? variant.background : WellowColors.bgDisabled,
        borderRadius: _radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WellowSpacing.s16,
                vertical: WellowSpacing.s12,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: WellowTextStyles.t6.copyWith(
                    color: looksEnabled ? variant.foreground : WellowColors.fgDisabled,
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
