import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// "모두 동의하기" 줄.
class OnboardingConsentAllRow extends StatelessWidget {
  const OnboardingConsentAllRow({
    required this.isAgreed,
    required this.isHighlighted,
    required this.onTap,
    super.key,
  });

  final bool isAgreed;

  /// 필수 항목에 모두 동의했으면 바탕이 옅은 주황이 된다(Figma F1-03b).
  final bool isHighlighted;
  final VoidCallback onTap;

  static const _radius = BorderRadius.all(Radius.circular(8));

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: isAgreed,
      child: Material(
        color: isHighlighted ? WellowColors.primaryLow : WellowColors.surfaceLow,
        borderRadius: _radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: Padding(
            padding: const EdgeInsets.all(WellowSpacing.s16),
            child: Row(
              spacing: WellowSpacing.s12,
              children: [
                SvgPicture.asset(
                  'assets/icons/ic_check_circle_${isAgreed ? 'on' : 'off'}.svg',
                  width: 24,
                  height: 24,
                ),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context).onboardingConsentAll,
                    style: WellowTextStyles.t6,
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

/// 동의 문서 한 줄. 전문이 있으면 왼쪽 체크는 동의를, 이름과 화살표는 전문을 연다.
/// 전문이 없으면 화살표 없이 줄 전체가 동의를 바꾼다.
class OnboardingConsentRow extends StatelessWidget {
  const OnboardingConsentRow({
    required this.title,
    required this.isRequired,
    required this.isAgreed,
    required this.onToggle,
    required this.onOpen,
    super.key,
  });

  final String title;
  final bool isRequired;
  final bool isAgreed;
  final VoidCallback onToggle;

  /// 전문이 없으면 null이다.
  final VoidCallback? onOpen;

  static const double _minHeight = 44;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final badge = isRequired ? l10n.onboardingConsentRequired : l10n.onboardingConsentOptional;
    final onOpen = this.onOpen;
    final check = Padding(
      padding: const EdgeInsets.only(left: WellowSpacing.s16, right: WellowSpacing.s12),
      child: SvgPicture.asset(
        'assets/icons/ic_check_${isAgreed ? 'on' : 'off'}.svg',
        width: 24,
        height: 20,
      ),
    );
    final name = Padding(
      padding: const EdgeInsets.only(
        top: WellowSpacing.s12,
        right: WellowSpacing.s16,
        bottom: WellowSpacing.s12,
      ),
      child: Row(
        children: [
          Text(
            badge,
            style: WellowTextStyles.t8.copyWith(
              color: isRequired ? WellowColors.primary : WellowColors.onSurfaceContainerHigh,
            ),
          ),
          // Figma 간격 6
          const SizedBox(width: 6),
          Expanded(child: Text(title, style: WellowTextStyles.b7)),
          if (onOpen != null)
            SvgPicture.asset('assets/icons/ic_chevron_right.svg', width: 16, height: 16),
        ],
      ),
    );

    Widget toggle(Widget child) => Semantics(
      checked: isAgreed,
      label: '$badge, $title',
      excludeSemantics: true,
      // 자식의 탭 동작이 가려지므로 VoiceOver 두 번 탭도 여기서 받는다.
      onTap: onToggle,
      child: InkWell(onTap: onToggle, child: child),
    );

    if (onOpen == null) {
      return toggle(
        Row(
          children: [
            check,
            Expanded(child: name),
          ],
        ),
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          toggle(
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Center(widthFactor: 1, child: check),
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.onboardingConsentOpen(title),
              excludeSemantics: true,
              onTap: onOpen,
              child: InkWell(onTap: onOpen, child: name),
            ),
          ),
        ],
      ),
    );
  }
}
