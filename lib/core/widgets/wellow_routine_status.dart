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
    String label(WellowRoutineState s) => switch (s) {
      WellowRoutineState.done => l10n.routineStatusDone,
      WellowRoutineState.partial => l10n.routineStatusPartial,
      WellowRoutineState.missed => l10n.routineStatusMissed,
      WellowRoutineState.planned => l10n.routineStatusPlanned,
    };

    return Container(
      constraints: const BoxConstraints(minHeight: minHeight),
      // Figma는 좌우 5. 간격 토큰에 없어 4를 쓴다.
      padding: const EdgeInsets.all(WellowSpacing.s4),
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
                  onTap: onChanged == null ? null : () => onChanged!(s),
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
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: onTap != null,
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
                  color: selected ? WellowColors.surface : WellowColors.onSurfaceContainerHighest,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
