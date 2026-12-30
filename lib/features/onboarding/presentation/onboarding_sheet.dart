import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';

/// 온보딩의 아래에서 올라오는 시트를 연다. 그냥 닫으면 null을 준다.
Future<T?> showOnboardingSheet<T>(BuildContext context, {required WidgetBuilder builder}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WellowColors.surface,
      barrierColor: WellowColors.onSurface.withValues(alpha: 0.46),
      barrierLabel: AppLocalizations.of(context).commonClose,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: builder,
    );

/// 값을 고르고 "확인"을 누르는 시트의 틀. 내용이 길면 가운데만 스크롤한다.
class OnboardingPickerSheet extends StatelessWidget {
  const OnboardingPickerSheet({
    required this.header,
    required this.child,
    required this.onConfirm,
    super.key,
  });

  final Widget header;
  final Widget child;

  /// 아직 확인할 수 없으면 null.
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Flexible(child: SingleChildScrollView(child: child)),
        Padding(
          padding: EdgeInsets.fromLTRB(
            WellowSpacing.s20,
            WellowSpacing.s16,
            WellowSpacing.s20,
            math.max(MediaQuery.viewPaddingOf(context).bottom, WellowSpacing.s16),
          ),
          child: WellowButton(
            label: AppLocalizations.of(context).commonConfirm,
            onPressed: onConfirm,
          ),
        ),
      ],
    );
  }
}
