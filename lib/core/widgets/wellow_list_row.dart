import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// Figma `설정 목록`의 한 줄(F7-01 등). 흰 바탕에 왼쪽 제목, 오른쪽 지금 값과 `›`.
/// 회색 상자로 된 [WellowSettingRow]와 달리 목록 안에 줄만 이어 붙인다.
///
/// Figma 줄 높이는 38이지만 누르는 영역을 44 이상으로 맞추려고(컨벤션 8절) 44로 둔다.
class WellowListRow extends StatelessWidget {
  const WellowListRow({required this.title, required this.onTap, this.value = '', super.key});

  final String title;

  /// 오른쪽에 보이는 지금 값. 비우면 `›`만 보인다.
  final String value;

  /// null이면 누를 수 없다. 아직 만들지 않은 화면으로 가는 줄에 쓴다.
  final VoidCallback? onTap;

  static const double minHeight = 44;

  @override
  Widget build(BuildContext context) {
    final valueStyle = WellowTextStyles.b7.copyWith(color: WellowColors.onSurfaceContainerHighest);
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s12),
            // 제목과 값이 각각 줄의 절반까지 쓰고, 넘치면 줄을 바꾼다.
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: WellowTextStyles.b7.copyWith(color: WellowColors.onSurface),
                  ),
                ),
                const SizedBox(width: WellowSpacing.s8),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (value.isNotEmpty) ...[
                        Flexible(
                          child: Text(value, style: valueStyle, textAlign: TextAlign.end),
                        ),
                        const SizedBox(width: WellowSpacing.s12),
                      ],
                      ExcludeSemantics(child: Text('›', style: valueStyle)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
