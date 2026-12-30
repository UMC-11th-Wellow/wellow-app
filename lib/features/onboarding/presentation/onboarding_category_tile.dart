import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// F1-06의 영역 타일. [onTap]이 null이면 더 고를 수 없는 흐린 모양이 된다.
class OnboardingCategoryTile extends StatelessWidget {
  const OnboardingCategoryTile({
    required this.label,
    required this.iconAsset,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final String label;
  final String iconAsset;
  final bool isSelected;
  final VoidCallback? onTap;

  static const double minHeight = 120;
  static const double disabledOpacity = 0.4;
  static const _radius = BorderRadius.all(Radius.circular(16));

  @override
  Widget build(BuildContext context) {
    final isEnabled = onTap != null;
    return Semantics(
      checked: isSelected,
      enabled: isEnabled,
      child: Material(
        color: isSelected ? WellowColors.primaryLow : WellowColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: isSelected
              ? const BorderSide(color: WellowColors.primary, width: 1.5)
              : BorderSide(
                  color: isEnabled
                      ? WellowColors.onSurfaceContainerMid
                      : WellowColors.onSurfaceLowest,
                ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WellowSpacing.s16,
                vertical: WellowSpacing.s12,
              ),
              child: Opacity(
                opacity: isEnabled ? 1 : disabledOpacity,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(iconAsset, width: 48, height: 48),
                    const SizedBox(height: WellowSpacing.s12),
                    Text(label, textAlign: TextAlign.center, style: WellowTextStyles.t6),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
