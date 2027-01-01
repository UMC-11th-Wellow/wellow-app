import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';

/// Figma `Divider`. 너비는 부모를 꽉 채운다.
class WellowDivider extends StatelessWidget {
  /// `Divider / Section`. 서로 다른 콘텐츠 묶음 사이에 쓰는 두께 4의 선.
  const WellowDivider.section({super.key}) : thickness = 4, color = WellowColors.surfaceLowest;

  /// `Divider / Boundary`. 목록 줄이나 안쪽 요소 사이에 쓰는 두께 1의 선.
  const WellowDivider.boundary({super.key}) : thickness = 1, color = WellowColors.onSurfaceLowest;

  /// `Divider / List & Inset`. 목록 줄이나 안쪽 요소 사이에 쓰는 옅은 두께 1의 선.
  /// V2 화면 목록 사이 선은 대부분 이것이다.
  const WellowDivider.list({super.key}) : thickness = 1, color = WellowColors.surfaceLow;

  final double thickness;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: thickness,
      width: double.infinity,
      child: ColoredBox(color: color),
    );
  }
}
