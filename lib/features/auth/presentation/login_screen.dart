import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';
import 'package:wellow_app/features/auth/application/login_notifier.dart';
import 'package:wellow_app/features/auth/data/login_result.dart';
import 'package:wellow_app/features/auth/data/social_sign_in.dart';
import 'package:wellow_app/features/auth/presentation/login_button.dart';

/// F1-02 소셜 로그인. 처음 온 계정이면 가입까지 된다.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({required this.onDone, super.key});

  static const path = '/login';

  final ValueChanged<LoginResult> onDone;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// 로그인하지 못한 이유. 다시 누르면 지운다.
  Exception? _error;

  Future<void> _login(SocialProvider provider) async {
    // 버튼이 꺼지기 전에 두 번 눌리면 로그인 창이 겹친다.
    if (ref.read(loginProvider) != null) return;
    setState(() => _error = null);
    try {
      final result = await ref.read(loginProvider.notifier).login(provider);
      if (mounted) widget.onDone(result);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  String _messageOf(AppLocalizations l10n, Exception error) => switch (error) {
    SocialSignInException(isCancelled: true) => l10n.loginCancelled,
    // 다시 시도하기 전에 사용자가 알아야 하는 이유만 따로 알린다.
    ApiException(code: ApiException.networkError || 'ACCOUNT_DELETING') => errorMessage(
      l10n,
      error,
    ),
    _ => l10n.loginFailed,
  };

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final inProgress = ref.watch(loginProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _Body(
          notice: error == null ? null : _messageOf(AppLocalizations.of(context), error),
        ),
      ),
      bottomNavigationBar: WellowBottomAction(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // Figma `cta`: 버튼 사이 10
          spacing: 10,
          children: [
            for (final provider in SocialProvider.values)
              LoginButton(
                provider: provider,
                isLoading: inProgress == provider,
                onPressed: inProgress == null ? () => _login(provider) : null,
              ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.notice});

  final String? notice;

  // Figma `body`에서 웰리의 위치와 크기.
  static const double _wellyTop = 205;
  static const double _wellyHeight = 226.6;
  static const double _wellyWidth = 206;
  static const double _wellyMinHeight = 120;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notice = this.notice;
    return LayoutBuilder(
      builder: (context, constraints) {
        // 작은 화면에서도 한눈에 보이게 웰리를 줄인다.
        final wellyHeight = (constraints.maxHeight - _wellyTop - WellowSpacing.s8).clamp(
          _wellyMinHeight,
          _wellyHeight,
        );
        return Stack(
          // 본문이 짧아도 안내가 버튼 바로 위에 오게 자리를 모두 채운다.
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                WellowSpacing.s20,
                34,
                WellowSpacing.s20,
                // 글자가 커서 스크롤될 때 안내에 가린 부분도 볼 수 있게 한다.
                notice == null ? WellowSpacing.s8 : 48 + WellowSpacing.s16 + WellowSpacing.s8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SvgPicture.asset(
                    'assets/images/img_logo_horizontal.svg',
                    width: 94,
                    semanticsLabel: l10n.appTitle,
                  ),
                  const SizedBox(height: 53),
                  Semantics(header: true, child: Text(l10n.loginTitle, style: WellowTextStyles.t3)),
                  const SizedBox(height: 43),
                  SizedBox(
                    height: wellyHeight,
                    child: Center(
                      child: WellyCharacter(
                        pose: WellyPose.greet,
                        width: math.min(wellyHeight, _wellyWidth),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (notice != null)
              Positioned(
                left: WellowSpacing.s20,
                right: WellowSpacing.s20,
                top: 0,
                // WellowBottomAction의 그라데이션 16에 가리지 않게 한다.
                bottom: WellowSpacing.s16,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  // 작은 화면에서 글자를 키워 안내가 본문보다 길어지면 스크롤해서 읽는다.
                  child: SingleChildScrollView(child: _Notice(message: notice)),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Figma `로그인 안내`(F1-02a·b).
class _Notice extends StatelessWidget {
  const _Notice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(
          horizontal: WellowSpacing.s16,
          vertical: WellowSpacing.s12,
        ),
        decoration: const BoxDecoration(
          color: WellowColors.surfaceUltimate,
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: WellowTextStyles.b7.copyWith(color: WellowColors.onPrimary),
        ),
      ),
    );
  }
}
