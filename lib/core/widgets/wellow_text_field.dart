import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// F7-02 `이름 입력`처럼 회색 상자 안에 글을 쓰고 오른쪽에 글자 수(`2/10`)를 보여 주는 한 줄 입력칸.
/// 글자 수는 서버와 같이 화면에 보이는 글자(grapheme) 기준으로 센다.
class WellowTextField extends StatelessWidget {
  const WellowTextField({
    required this.controller,
    required this.maxLength,
    required this.semanticLabel,
    this.onChanged,
    super.key,
  });

  final TextEditingController controller;
  final int maxLength;

  /// VoiceOver가 읽을 입력칸 이름. 화면 제목과 같게 둔다.
  final String semanticLabel;
  final ValueChanged<String>? onChanged;

  static const double minHeight = 58;
  static const _radius = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    // 이름과 글 쓰는 칸이 VoiceOver에서 한 칸으로 읽히도록 합친다.
    return MergeSemantics(
      child: Semantics(
        label: semanticLabel,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: minHeight),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: WellowColors.surfaceLowest,
              borderRadius: _radius,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      onChanged: onChanged,
                      style: WellowTextStyles.t6,
                      cursorColor: WellowColors.primary,
                      inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isCollapsed: true,
                        contentPadding: EdgeInsets.symmetric(vertical: WellowSpacing.s16),
                      ),
                    ),
                  ),
                  const SizedBox(width: WellowSpacing.s8),
                  ExcludeSemantics(
                    child: ValueListenableBuilder(
                      valueListenable: controller,
                      builder: (context, value, _) => Text(
                        '${value.text.characters.length}/$maxLength',
                        style: WellowTextStyles.b8.copyWith(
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
      ),
    );
  }
}
