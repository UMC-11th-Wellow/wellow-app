import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/auth/data/social_sign_in.dart';

/// Figma `로그인 버튼`. 색은 제공자마다 정해져 있다.
class LoginButton extends StatelessWidget {
  const LoginButton({
    required this.provider,
    required this.isLoading,
    required this.onPressed,
    super.key,
  });

  final SocialProvider provider;

  /// 이 제공자로 로그인하는 중이면 아이콘 자리에 진행 표시가 돈다.
  final bool isLoading;

  /// null이면 누를 수 없다. 로그인하는 동안만 그러므로 모양은 바꾸지 않는다.
  final VoidCallback? onPressed;

  static const double _iconSize = 22;
  static const _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, background, foreground) = switch (provider) {
      SocialProvider.kakao => (l10n.loginKakao, WellowColors.loginKakaoBg, WellowColors.onSurface),
      SocialProvider.apple => (l10n.loginApple, WellowColors.labelStrong, WellowColors.surface),
      SocialProvider.google => (l10n.loginGoogle, WellowColors.surface, WellowColors.onSurface),
    };
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: _radius,
          side: provider == SocialProvider.google
              ? const BorderSide(color: WellowColors.loginGoogleBorder)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: onPressed,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: WellowButton.minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WellowSpacing.s20,
                vertical: WellowSpacing.s12,
              ),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: _iconSize,
                    child: isLoading
                        ? CircularProgressIndicator(strokeWidth: 2, color: foreground)
                        : SvgPicture.asset(
                            'assets/icons/ic_login_${provider.name}.svg',
                            excludeFromSemantics: true,
                          ),
                  ),
                  const SizedBox(width: WellowSpacing.s8),
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: WellowTextStyles.t6.copyWith(color: foreground),
                    ),
                  ),
                  // 글자가 버튼 가운데에 오도록 아이콘만큼 비운다.
                  const SizedBox(width: WellowSpacing.s8 + _iconSize),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
