import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';

/// Figma `Progress / 320 · 50%`. 몇 단계 중 어디쯤인지 보여 주는 높이 4의 막대.
class WellowProgressBar extends StatelessWidget {
  const WellowProgressBar({required this.value, super.key});

  /// 0부터 1 사이. 범위를 넘으면 잘라서 쓴다.
  final double value;

  static const double height = 4;
  static const _radius = BorderRadius.all(Radius.circular(2));

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(clamped * 100).round()}%',
      child: Container(
        height: height,
        alignment: Alignment.centerLeft,
        decoration: const BoxDecoration(color: WellowColors.onSurfaceLowest, borderRadius: _radius),
        child: FractionallySizedBox(
          widthFactor: clamped,
          heightFactor: 1,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: WellowColors.primary, borderRadius: _radius),
          ),
        ),
      ),
    );
  }
}
