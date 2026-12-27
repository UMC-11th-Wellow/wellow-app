import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// 첫 화면을 만들기 전까지 쓰는 임시 화면.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.appTitle, style: WellowTextStyles.t3.copyWith(color: WellowColors.primary)),
              const SizedBox(height: WellowSpacing.s8),
              Text(l10n.homeSetupDone, style: WellowTextStyles.b5),
            ],
          ),
        ),
      ),
    );
  }
}
