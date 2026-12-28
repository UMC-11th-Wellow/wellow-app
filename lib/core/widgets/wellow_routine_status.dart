import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// 오늘 실천한 정도. Figma `Routine status`의 네 상태.
enum WellowRoutineState { done, partial, missed, planned }

/// Figma `Routine status`. 네 칸 중 고른 칸만 검게 칠한다.
/// [onChanged]가 null이면 보여 주기만 한다.
class WellowRoutineStatus extends StatelessWidget {
  const WellowRoutineStatus({required this.value, this.onChanged, super.key});

  final WellowRoutineState? value;
  final ValueChanged<WellowRoutineState>? onChanged;

  static const double minHeight = 48;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onChanged = this.onChanged;
    String label(WellowRoutineState s) => switch (s) {
      WellowRoutineState.done => l10n.routineStatusDone,
      WellowRoutineState.partial => l10n.routineStatusPartial,
      WellowRoutineState.missed => l10n.routineStatusMissed,
      WellowRoutineState.planned => l10n.routineStatusPlanned,
    };

    return Container(
      constraints: const BoxConstraints(minHeight: minHeight),
      // Figma는 좌우 5. 간격 토큰에 없어 4를 쓴다.
      // 위아래 여백 4는 칸이 가져가서, 칸을 누르는 영역이 48이 되게 한다.
      padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s4),
      decoration: const BoxDecoration(
        color: WellowColors.surfaceLowest,
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, s) in WellowRoutineState.values.indexed) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                child: _Segment(
                  label: label(s),
                  selected: s == value,
                  onTap: onChanged == null ? null : () => onChanged(s),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  static const _radius = BorderRadius.all(Radius.circular(11));

  @override
  Widget build(BuildContext context) {
    // 바깥(여백 포함)과 안쪽(눌림 효과) 두 곳이 누름을 받으므로, VoiceOver에는 한 칸으로 합친다.
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: onTap != null,
        // 보이는 칸은 40이지만 위아래 여백 4까지 눌러지게 해 누르는 영역을 48로 만든다(컨벤션 8절).
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: WellowSpacing.s4),
            child: Material(
              color: selected ? WellowColors.onSurface : Colors.transparent,
              borderRadius: _radius,
              child: InkWell(
                onTap: onTap,
                borderRadius: _radius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Center(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: WellowTextStyles.t8.copyWith(
                        color: selected
                            ? WellowColors.surface
                            : WellowColors.onSurfaceContainerHighest,
                      ),
                    ),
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
