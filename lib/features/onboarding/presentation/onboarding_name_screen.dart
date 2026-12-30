import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';
import 'package:wellow_app/core/widgets/wellow_progress_bar.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_name_notifier.dart';
import 'package:wellow_app/features/onboarding/presentation/onboarding_name_field.dart';

/// F1-04 웰리 만나기. 웰리가 부를 이름을 정한다.
class OnboardingNameScreen extends ConsumerStatefulWidget {
  const OnboardingNameScreen({required this.onBack, required this.onNext, super.key});

  final VoidCallback onBack;

  /// 이름을 정했거나 건너뛰었을 때 불린다.
  final VoidCallback onNext;

  @override
  ConsumerState<OnboardingNameScreen> createState() => _OnboardingNameScreenState();
}

class _OnboardingNameScreenState extends ConsumerState<OnboardingNameScreen> {
  // 다음 화면에서 돌아와도 쓴 이름이 남아 있게 한다. ref는 필드를 만들 때 쓸 수 없어 late로 둔다.
  late final _controller = TextEditingController(text: ref.read(onboardingNameProvider));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (OnboardingNameNotifier.normalize(_controller.text) == null) return;
    ref.read(onboardingNameProvider.notifier).save(_controller.text);
    _leave();
  }

  void _skip() {
    ref.read(onboardingNameProvider.notifier).skip();
    _controller.clear();
    _leave();
  }

  void _leave() {
    FocusScope.of(context).unfocus();
    widget.onNext();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Scaffold 안에서는 키보드 높이가 0으로 보이므로 여기서 읽는다.
    final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return ValueListenableBuilder(
      valueListenable: _controller,
      builder: (context, value, body) {
        final hasName = OnboardingNameNotifier.normalize(value.text) != null;
        return Scaffold(
          appBar: WellowHeader(
            onBack: widget.onBack,
            action: hasName ? null : WellowHeaderAction(label: l10n.commonSkip, onTap: _skip),
          ),
          body: body,
          bottomNavigationBar: WellowBottomAction(
            child: WellowButton(label: l10n.commonNext, onPressed: hasName ? _next : null),
          ),
        );
      },
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(WellowSpacing.s20, WellowSpacing.s4, WellowSpacing.s20, 0),
            child: WellowProgressBar(value: 0.25),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(WellowSpacing.s20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(l10n.onboardingNameTitle, style: WellowTextStyles.t3),
                  ),
                  const SizedBox(height: WellowSpacing.s8),
                  Text(
                    l10n.onboardingNameSubtitle,
                    style: WellowTextStyles.b7.copyWith(
                      color: WellowColors.onSurfaceContainerHighest,
                    ),
                  ),
                  SizedBox(height: isKeyboardOpen ? WellowSpacing.s8 : WellowSpacing.s24),
                  _Welly(isSmall: isKeyboardOpen),
                  SizedBox(
                    height: isKeyboardOpen
                        ? WellowSpacing.s12
                        : WellowSpacing.s24 + WellowSpacing.s4,
                  ),
                  OnboardingNameField(
                    controller: _controller,
                    maxLength: OnboardingNameNotifier.maxLength,
                    hint: l10n.onboardingNameHint,
                    onSubmitted: _next,
                  ),
                  const SizedBox(height: WellowSpacing.s12),
                  Text(
                    l10n.onboardingNameHelper,
                    style: WellowTextStyles.b8.copyWith(
                      color: WellowColors.onSurfaceContainerHighest,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// `Welly / 02 인사`. 키보드가 올라오면 입력칸이 가려지지 않게 작아진다(F1-04a).
class _Welly extends StatelessWidget {
  const _Welly({required this.isSmall});

  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        width: isSmall ? 106 : 190,
        height: isSmall ? 117 : 209,
        child: Image.asset(
          'assets/images/img_welly_greeting.png',
          excludeFromSemantics: true,
          // 원본이 커서(1254px) 화면에 필요한 만큼만 읽는다.
          cacheWidth: (190 * MediaQuery.devicePixelRatioOf(context)).round(),
        ),
      ),
    );
  }
}
