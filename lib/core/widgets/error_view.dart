import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';

/// 오류를 사용자에게 보여 줄 문구로 바꾼다. 스낵바처럼 [ErrorView]를 쓰지 않는 곳에서도 쓴다.
String errorMessage(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: ApiException.networkError) => l10n.errorNetwork,
  ApiException(:final message?) => message,
  _ => l10n.errorUnknown,
};

/// 화면을 불러오지 못했을 때 본문 자리를 모두 채우는 공통 화면.
/// 인터넷 연결 오류는 F9-N 모양이고, 디자인이 없는 나머지 오류는 [ErrorView.inline]과 같다.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.error, required this.onRetry, super.key}) : _isInline = false;

  /// 화면 일부만 불러오지 못했을 때 그 자리에 넣는 작은 모양. 스크롤 안에도 넣을 수 있다.
  const ErrorView.inline({required this.error, required this.onRetry, super.key})
    : _isInline = true;

  final Object error;
  final VoidCallback onRetry;
  final bool _isInline;

  @override
  Widget build(BuildContext context) => switch (error) {
    ApiException(code: ApiException.networkError) when !_isInline => _NetworkError(
      onRetry: onRetry,
    ),
    _ => _ErrorMessage(error: error, onRetry: onRetry),
  };
}

/// F9-N 인터넷 연결을 확인해 주세요.
class _NetworkError extends StatelessWidget {
  const _NetworkError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            // Figma에서 상태 표시줄 아래로 120 내려와 시작한다.
            padding: const EdgeInsets.fromLTRB(
              WellowSpacing.s24,
              120,
              WellowSpacing.s24,
              WellowSpacing.s24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(
                  height: 144,
                  child: Center(child: WellyCharacter(pose: WellyPose.front, width: 132)),
                ),
                const SizedBox(height: WellowSpacing.s20),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.errorNetworkTitle,
                    textAlign: TextAlign.center,
                    style: WellowTextStyles.t3,
                  ),
                ),
                const SizedBox(height: WellowSpacing.s16),
                Text(
                  l10n.errorNetworkBody,
                  textAlign: TextAlign.center,
                  style: WellowTextStyles.b7.copyWith(
                    color: WellowColors.onSurfaceContainerHighest,
                  ),
                ),
              ],
            ),
          ),
        ),
        WellowBottomAction(
          child: WellowButton(label: l10n.commonRetry, onPressed: onRetry),
        ),
      ],
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(WellowSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              errorMessage(l10n, error),
              style: WellowTextStyles.b5,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: WellowSpacing.s16),
            TextButton(
              onPressed: onRetry,
              child: Text(
                l10n.commonRetry,
                style: WellowTextStyles.t6.copyWith(color: WellowColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
