import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// Figma `Wellow V2 / Setting Row`. 왼쪽 제목, 오른쪽 지금 값과 `›`. 누르면 값을 바꾸는 곳으로 간다.
class WellowSettingRow extends StatelessWidget {
  const WellowSettingRow({
    required this.title,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String title;
  final String value;
  final VoidCallback? onTap;

  static const double minHeight = 58;
  static const _radius = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) {
    final valueStyle = WellowTextStyles.b7.copyWith(color: WellowColors.onSurfaceContainerHigh);
    return Semantics(
      button: true,
      child: Material(
        color: WellowColors.surfaceLow,
        borderRadius: _radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WellowSpacing.s16,
                vertical: WellowSpacing.s8,
              ),
              // 제목과 값이 각각 줄의 절반까지 쓰고, 넘치면 줄을 바꾼다.
              // 짧으면 제목은 왼쪽, 값과 화살표는 오른쪽 끝에 붙는다.
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: Text(title, style: WellowTextStyles.t7)),
                  const SizedBox(width: WellowSpacing.s8),
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(value, style: valueStyle, textAlign: TextAlign.end),
                        ),
                        ExcludeSemantics(child: Text('  ›', style: valueStyle)),
                      ],
                    ),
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
