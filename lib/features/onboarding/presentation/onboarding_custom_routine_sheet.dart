import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routines_notifier.dart';

/// F1-07a 직접 입력 시트를 연다. "추가하기"를 누르면 쓴 글을, 그냥 닫으면 null을 준다.
Future<String?> showOnboardingCustomRoutineSheet(BuildContext context) => showModalBottomSheet(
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
  builder: (context) => const OnboardingCustomRoutineSheet(),
);

class OnboardingCustomRoutineSheet extends StatefulWidget {
  const OnboardingCustomRoutineSheet({super.key});

  @override
  State<OnboardingCustomRoutineSheet> createState() => _OnboardingCustomRoutineSheetState();
}

class _OnboardingCustomRoutineSheetState extends State<OnboardingCustomRoutineSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_controller.text.trim().isEmpty) return;
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      // 키보드 위 16과 홈 바 중 큰 값만큼 띄운다.
      padding: EdgeInsets.only(
        bottom: math.max(media.viewInsets.bottom + WellowSpacing.s16, media.viewPadding.bottom),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: WellowSpacing.s8),
            const Center(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WellowColors.onSurfaceLowest,
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                ),
                child: SizedBox(width: 36, height: 4),
              ),
            ),
            const SizedBox(height: WellowSpacing.s12),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(l10n.onboardingRoutineCustomTitle, style: WellowTextStyles.t4),
                  ),
                ),
                // 누르는 영역은 48로 두고 `×`는 Figma처럼 오른쪽 끝에 가깝게 놓는다.
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: l10n.commonClose,
                  constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                  icon: SvgPicture.asset('assets/icons/ic_close.svg', width: 16, height: 16),
                ),
              ],
            ),
            const SizedBox(height: WellowSpacing.s8),
            _NameField(controller: _controller, onSubmitted: _submit),
            const SizedBox(height: WellowSpacing.s16),
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, value, _) => WellowButton(
                label: l10n.onboardingRoutineAdd,
                onPressed: value.text.trim().isEmpty ? null : _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 시트가 열리면 바로 쓰므로 주황 테두리가 늘 보인다.
class _NameField extends StatefulWidget {
  const _NameField({required this.controller, required this.onSubmitted});

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const maxLength = OnboardingRoutinesNotifier.maxNameLength;
    return MergeSemantics(
      child: Semantics(
        label: AppLocalizations.of(context).onboardingRoutineCustomTitle,
        // 글자 수나 여백을 눌러도 쓰기 시작한다.
        child: GestureDetector(
          onTap: _focusNode.requestFocus,
          excludeFromSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s12),
            decoration: BoxDecoration(
              color: WellowColors.surface,
              borderRadius: const BorderRadius.all(Radius.circular(10)),
              border: Border.all(color: WellowColors.primary),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focusNode,
                    autofocus: true,
                    style: WellowTextStyles.b7,
                    cursorColor: WellowColors.primary,
                    textInputAction: TextInputAction.done,
                    // onSubmitted를 쓰면 비어 있어도 키보드가 닫힌다.
                    onEditingComplete: widget.onSubmitted,
                    inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.symmetric(vertical: WellowSpacing.s12),
                    ),
                  ),
                ),
                const SizedBox(width: WellowSpacing.s8),
                ExcludeSemantics(
                  child: ValueListenableBuilder(
                    valueListenable: widget.controller,
                    builder: (context, value, _) => Text(
                      '${value.text.characters.length}/$maxLength',
                      style: WellowTextStyles.b10.copyWith(
                        color: WellowColors.onSurfaceContainerHighest,
                      ),
                    ),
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
