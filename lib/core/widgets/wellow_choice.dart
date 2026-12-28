import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// Figma `Wellow V2 / Choice`의 오른쪽 표시.
enum WellowChoiceType {
  /// 여러 개 중 하나만 고른다(동그라미). 고르면 바탕이 옅은 주황이 된다.
  radio,

  /// 여러 개를 고를 수 있다(네모 체크).
  checkbox,

  /// 다른 화면으로 넘어간다(`›`).
  link,
}

/// 제목과 설명 두 줄짜리 선택 줄.
class WellowChoice extends StatelessWidget {
  const WellowChoice({
    required this.title,
    required this.subtitle,
    required this.type,
    required this.onTap,
    this.isSelected = false,
    super.key,
  });

  final String title;
  final String subtitle;
  final WellowChoiceType type;
  final VoidCallback? onTap;

  /// [WellowChoiceType.link]에서는 쓰지 않는다.
  final bool isSelected;

  static const double minHeight = 72;
  static const _radius = BorderRadius.all(Radius.circular(14));

  @override
  Widget build(BuildContext context) {
    final isHighlighted = type == WellowChoiceType.radio && isSelected;
    return Semantics(
      button: type == WellowChoiceType.link,
      checked: type == WellowChoiceType.link ? null : isSelected,
      inMutuallyExclusiveGroup: type == WellowChoiceType.radio,
      child: Material(
        color: isHighlighted ? WellowColors.primaryLow : WellowColors.surfaceLowest,
        borderRadius: _radius,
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
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(title, style: WellowTextStyles.t7),
                        const SizedBox(height: WellowSpacing.s4),
                        Text(
                          subtitle,
                          style: WellowTextStyles.b8.copyWith(
                            color: WellowColors.onSurfaceContainerHighest,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: WellowSpacing.s8),
                  ExcludeSemantics(
                    child: _Trailing(type: type, isSelected: isSelected),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Trailing extends StatelessWidget {
  const _Trailing({required this.type, required this.isSelected});

  final WellowChoiceType type;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 22,
      child: Center(
        child: switch (type) {
          WellowChoiceType.radio => Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: WellowColors.surface,
              shape: BoxShape.circle,
              border: isSelected
                  ? Border.all(color: WellowColors.primary, width: 6)
                  : Border.all(color: WellowColors.onSurfaceContainerMid, width: 1.5),
            ),
          ),
          WellowChoiceType.checkbox => Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? WellowColors.primary : WellowColors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(7)),
              border: isSelected ? null : Border.all(color: WellowColors.onSurfaceContainerMid),
            ),
            child: isSelected
                ? Text(
                    '✓',
                    textScaler: TextScaler.noScaling,
                    style: WellowTextStyles.t7.copyWith(color: WellowColors.surface),
                  )
                : null,
          ),
          WellowChoiceType.link => Text(
            '›',
            textScaler: TextScaler.noScaling,
            style: WellowTextStyles.t3.copyWith(color: WellowColors.onSurfaceContainerHighest),
          ),
        },
      ),
    );
  }
}
