import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// Figma `Wellow V2 / Toggle`. 제목·설명과 오른쪽 스위치. 줄 어디를 눌러도 켜고 끈다.
class WellowToggleRow extends StatelessWidget {
  const WellowToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  static const double minHeight = 72;

  // Figma F7-04a: 못 쓰는 줄은 줄 전체를 45%로 흐리게 그린다.
  static const double _disabledOpacity = 0.45;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final row = Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s12),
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
                _Switch(value: value),
              ],
            ),
          ),
        ),
      ),
    );
    if (onChanged != null) return row;
    return Opacity(opacity: _disabledOpacity, child: row);
  }
}

class _Switch extends StatelessWidget {
  const _Switch({required this.value});

  final bool value;

  static const _duration = Duration(milliseconds: 150);

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: _duration,
      width: 40,
      height: 24,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? WellowColors.primary : WellowColors.onSurfaceContainerMid,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: AnimatedAlign(
        duration: _duration,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: const DecoratedBox(
          decoration: BoxDecoration(color: WellowColors.surface, shape: BoxShape.circle),
          child: SizedBox.square(dimension: 18),
        ),
      ),
    );
  }
}
