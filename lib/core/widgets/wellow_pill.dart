import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// F7-01 `플러스 구독 중`처럼 이름 옆에 붙는 작은 알약 모양 표시. 누를 수 없다.
class WellowPill extends StatelessWidget {
  const WellowPill({required this.label, super.key});

  final String label;

  // Figma 값. 간격 토큰에 없지만 4로 바꾸면 알약 높이가 24에서 28로 커진다.
  static const double _verticalPadding = 2;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: WellowColors.primaryLow,
        borderRadius: BorderRadius.all(Radius.circular(100)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: WellowSpacing.s12,
          vertical: _verticalPadding,
        ),
        child: Text(label, style: WellowTextStyles.t8.copyWith(color: WellowColors.primary)),
      ),
    );
  }
}
