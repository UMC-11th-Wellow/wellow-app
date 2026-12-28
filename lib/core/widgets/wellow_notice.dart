import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// Figma `Wellow V2 / Notice`의 분위기.
enum WellowNoticeTone {
  /// 회색 바탕. 그냥 알려 주는 말(`Note`, `Detail`, `Warning`, `Info`).
  neutral(WellowColors.surfaceLowest, WellowColors.surfaceContainerHighest),

  /// 옅은 주황 바탕에 빨간 제목. 되돌릴 수 없는 일을 알린다(`Danger`, `Caution`, `Alert`).
  caution(WellowColors.primaryLow, WellowColors.pointRed),

  /// 옅은 주황 바탕에 진한 주황 제목. 따로 챙겨야 할 일을 알린다(`Plan`).
  plan(WellowColors.primaryLow, WellowColors.primaryHigh);

  const WellowNoticeTone(this.background, this.titleColor);

  final Color background;
  final Color titleColor;
}

/// 제목과 설명이 있는 안내 상자.
class WellowNotice extends StatelessWidget {
  const WellowNotice({
    required this.title,
    required this.body,
    this.tone = WellowNoticeTone.neutral,
    super.key,
  });

  final String title;
  final String body;
  final WellowNoticeTone tone;

  static const double minHeight = 100;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: minHeight, minWidth: double.infinity),
      padding: const EdgeInsets.all(WellowSpacing.s16),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: WellowTextStyles.t7.copyWith(color: tone.titleColor)),
          const SizedBox(height: WellowSpacing.s4),
          Text(
            body,
            style: WellowTextStyles.b8.copyWith(color: WellowColors.surfaceContainerHighest),
          ),
        ],
      ),
    );
  }
}
