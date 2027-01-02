import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_name_notifier.dart';

/// F1-04 `이름 입력`. F7-02에 쓰는 `WellowTextField`와 달리
/// 높이가 54이고, 안내 글자가 있고, 누르면 주황 테두리가 생긴다.
class OnboardingNameField extends StatefulWidget {
  const OnboardingNameField({
    required this.controller,
    required this.hint,
    required this.onSubmitted,
    super.key,
  });

  final TextEditingController controller;

  /// 비어 있을 때 보이는 글자. VoiceOver가 읽는 입력칸 이름으로도 쓴다.
  final String hint;
  final VoidCallback onSubmitted;

  static const double minHeight = 54;

  @override
  State<OnboardingNameField> createState() => _OnboardingNameFieldState();
}

class _OnboardingNameFieldState extends State<OnboardingNameField> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subStyle = WellowTextStyles.b5.copyWith(color: WellowColors.onSurfaceContainerHighest);
    return MergeSemantics(
      child: Semantics(
        label: widget.hint,
        // 글자 수나 여백을 눌러도 쓰기 시작한다.
        child: GestureDetector(
          onTap: _focusNode.requestFocus,
          excludeFromSemantics: true,
          child: ListenableBuilder(
            listenable: _focusNode,
            builder: (context, child) => Container(
              constraints: const BoxConstraints(minHeight: OnboardingNameField.minHeight),
              padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s16),
              decoration: BoxDecoration(
                color: WellowColors.surfaceLowest,
                borderRadius: const BorderRadius.all(Radius.circular(12)),
                // 테두리가 없을 때도 자리를 차지해야 눌렀을 때 글자가 움직이지 않는다.
                border: Border.all(
                  color: _focusNode.hasFocus ? WellowColors.primary : WellowColors.surfaceLowest,
                ),
              ),
              child: child,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // 안내 글자를 직접 그려서 글자를 키우면 줄을 바꾸게 한다.
                      ValueListenableBuilder(
                        valueListenable: widget.controller,
                        builder: (context, value, child) =>
                            value.text.isEmpty && child != null ? child : const SizedBox.shrink(),
                        child: ExcludeSemantics(child: Text(widget.hint, style: subStyle)),
                      ),
                      TextField(
                        controller: widget.controller,
                        focusNode: _focusNode,
                        style: WellowTextStyles.b5,
                        cursorColor: WellowColors.primary,
                        textInputAction: TextInputAction.next,
                        // onSubmitted를 쓰면 이름이 비어 있어도 키보드가 닫힌다.
                        onEditingComplete: widget.onSubmitted,
                        inputFormatters: const [_NameLengthFormatter()],
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isCollapsed: true,
                          contentPadding: EdgeInsets.symmetric(vertical: WellowSpacing.s12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: WellowSpacing.s8),
                ExcludeSemantics(
                  child: ValueListenableBuilder(
                    valueListenable: widget.controller,
                    builder: (context, value, _) => Text(
                      '${OnboardingNameNotifier.lengthOf(value.text)}/${OnboardingNameNotifier.maxLength}',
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

/// 이름을 [OnboardingNameNotifier.maxLength]자까지만 쓰게 한다.
class _NameLengthFormatter extends TextInputFormatter {
  const _NameLengthFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    // 한글을 조합하는 중에 자르면 글자가 깨진다. 넘친 글자는 저장할 때 자른다.
    if (newValue.isComposingRangeValid && !newValue.composing.isCollapsed) return newValue;
    final text = OnboardingNameNotifier.truncate(newValue.text);
    if (text == newValue.text) return newValue;
    // 이미 꽉 찼으면 가운데에 끼워 써도 뒷글자가 밀려 지워지지 않게 한다.
    if (OnboardingNameNotifier.lengthOf(oldValue.text) == OnboardingNameNotifier.maxLength &&
        oldValue.selection.isCollapsed) {
      return oldValue;
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: newValue.selection.end.clamp(0, text.length)),
    );
  }
}
