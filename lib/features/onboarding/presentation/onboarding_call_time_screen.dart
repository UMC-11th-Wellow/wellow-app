import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/network/api_exception.dart';
import 'package:wellow_app/core/network/call_minute.dart';
import 'package:wellow_app/core/widgets/error_view.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/core/widgets/wellow_time_picker.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_call_time_notifier.dart';

/// F1-09 통화 시간. 웰리가 매일 전화할 시각을 고르고 온보딩을 마친다.
class OnboardingCallTimeScreen extends ConsumerWidget {
  const OnboardingCallTimeScreen({required this.onBack, required this.onDone, super.key});

  final VoidCallback onBack;

  /// 저장까지 끝났을 때 불린다.
  final VoidCallback onDone;

  Future<void> _finish(BuildContext context, WidgetRef ref) async {
    // 버튼이 꺼지기 전에 두 번 눌리면 저장이 끝나지 않았는데 넘어갈 수 있다.
    if (ref.read(onboardingFinishProvider)) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    try {
      await ref.read(onboardingFinishProvider.notifier).finish();
      if (context.mounted) onDone();
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage(l10n, error))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isSaving = ref.watch(onboardingFinishProvider);
    final secondaryStyle = WellowTextStyles.b7.copyWith(
      color: WellowColors.onSurfaceContainerHighest,
    );
    return PopScope(
      canPop: !isSaving,
      child: Scaffold(
        appBar: WellowHeader(
          onBack: () {
            if (!isSaving) onBack();
          },
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: WellowSpacing.s20,
            vertical: WellowSpacing.s16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(l10n.onboardingCallTimeTitle, style: WellowTextStyles.t3),
              ),
              const SizedBox(height: WellowSpacing.s8),
              Text(l10n.onboardingCallTimeSubtitle, style: secondaryStyle),
              const SizedBox(height: WellowSpacing.s24),
              const SizedBox(
                height: 143,
                child: Center(child: WellyCharacter(pose: WellyPose.cheer, width: 130)),
              ),
              const SizedBox(height: WellowSpacing.s20),
              IgnorePointer(
                ignoring: isSaving,
                child: WellowTimePicker(
                  value: ref.watch(onboardingCallTimeProvider),
                  earliest: callTimeEarliest,
                  latest: callTimeLatest,
                  // 바퀴가 도는 중에 저장을 시작했으면, 저장한 시각으로 돌아가게 새 값을 받지 않는다.
                  // 다시 그리기 전에 바퀴가 멈출 수 있어 isSaving 대신 지금 상태를 읽는다.
                  onChanged: (time) {
                    if (ref.read(onboardingFinishProvider)) return;
                    ref.read(onboardingCallTimeProvider.notifier).set(time);
                  },
                ),
              ),
              const SizedBox(height: WellowSpacing.s24),
              Text(
                l10n.onboardingCallTimeHelper,
                textAlign: TextAlign.center,
                style: secondaryStyle,
              ),
            ],
          ),
        ),
        bottomNavigationBar: WellowBottomAction(
          child: WellowButton(
            label: isSaving ? l10n.onboardingSettingSaving : l10n.commonNext,
            variant: isSaving ? WellowButtonVariant.muted : WellowButtonVariant.primary,
            onPressed: isSaving ? null : () => _finish(context, ref),
          ),
        ),
      ),
    );
  }
}
