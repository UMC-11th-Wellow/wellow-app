import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `Wellow / 목표 조절기`. 가운데 값과 양옆 `−` `+` 버튼.
/// 값을 얼마씩, 어디까지 바꿀지는 부르는 쪽이 정한다(서버 규칙).
/// 더 줄이거나 늘릴 수 없으면 그쪽 콜백을 null로 준다.
class WellowGoalStepper extends StatelessWidget {
  const WellowGoalStepper({
    required this.valueLabel,
    required this.onDecrease,
    required this.onIncrease,
    super.key,
  });

  /// 화면에 보이는 값. 예: `10분`.
  final String valueLabel;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  static const double minHeight = 82;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: valueLabel,
      // VoiceOver에서 위아래로 쓸어 값을 바꿀 수 있다.
      onIncrease: onIncrease,
      onDecrease: onDecrease,
      child: Container(
        constraints: const BoxConstraints(minHeight: minHeight),
        // 버튼 누르는 영역(48)을 넣으면 흰 버튼이 Figma(16)보다 1 안쪽(15)에 온다.
        padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s12),
        decoration: const BoxDecoration(
          color: WellowColors.surfaceLowest,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        child: Row(
          children: [
            _StepButton(symbol: '−', label: l10n.goalDecrease, onTap: onDecrease),
            Expanded(
              child: ExcludeSemantics(
                child: Text(valueLabel, textAlign: TextAlign.center, style: WellowTextStyles.t2),
              ),
            ),
            _StepButton(symbol: '+', label: l10n.goalIncrease, onTap: onIncrease),
          ],
        ),
      ),
    );
  }
}

/// 흰 42×40 알약 버튼. 누르는 영역은 48로 넓힌다.
class _StepButton extends StatelessWidget {
  const _StepButton({required this.symbol, required this.label, required this.onTap});

  final String symbol;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: Material(
              color: WellowColors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(22)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: SizedBox(
                  width: 42,
                  height: 40,
                  child: Center(
                    child: Text(
                      symbol,
                      textScaler: TextScaler.noScaling,
                      style: WellowTextStyles.t7.copyWith(
                        color: WellowColors.surfaceContainerHighest,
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
