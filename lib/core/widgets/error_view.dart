import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';

/// 오류를 사용자에게 보여 줄 문구로 바꾼다. 스낵바처럼 [ErrorView]를 쓰지 않는 곳에서도 쓴다.
String errorMessage(AppLocalizations l10n, Object error) => switch (error) {
  ApiException(code: ApiException.networkError) => l10n.errorNetwork,
  ApiException(:final message?) => message,
  _ => l10n.errorUnknown,
};

/// 화면을 불러오지 못했을 때 쓰는 공통 화면. 디자인이 확정되면 여기만 고친다.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.error, required this.onRetry, super.key});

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
