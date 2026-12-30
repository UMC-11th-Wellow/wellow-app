import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';

/// F1-08e·F1-08f의 목표값 바퀴. 가운데 주황 테두리 안에 온 값이 고른 값이다.
class OnboardingGoalWheel extends StatefulWidget {
  const OnboardingGoalWheel({
    required this.semanticLabel,
    required this.values,
    required this.initialValue,
    required this.unitLabel,
    required this.onChanged,
    super.key,
  });

  final String semanticLabel;
  final List<int> values;
  final int initialValue;
  final String unitLabel;
  final ValueChanged<int> onChanged;

  static const double height = 184;
  static const double _rowHeight = 36;
  static const double _bandHeight = 40;

  @override
  State<OnboardingGoalWheel> createState() => _OnboardingGoalWheelState();
}

class _OnboardingGoalWheelState extends State<OnboardingGoalWheel> {
  // 처음 값에 widget이 필요해 late로 만든다.
  late int _index = widget.values.indexOf(widget.initialValue);
  late final _controller = FixedExtentScrollController(initialItem: _index);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _index = index);
    widget.onChanged(widget.values[index]);
  }

  void _moveTo(int index) {
    if (index < 0 || index >= widget.values.length) return;
    // iOS "동작 줄이기"를 켠 사람에게는 미끄러지지 않고 바로 옮긴다.
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToItem(index);
    } else {
      _controller.animateToItem(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  String _label(int index) => '${widget.values[index]}${widget.unitLabel}';

  @override
  Widget build(BuildContext context) {
    final canUp = _index < widget.values.length - 1;
    final canDown = _index > 0;
    // 바퀴 숫자는 WellowTimePicker처럼 글자 크기 설정을 따르지 않고, VoiceOver에서 위아래로 쓸어 바꾼다.
    return Semantics(
      label: widget.semanticLabel,
      value: _label(_index),
      increasedValue: canUp ? _label(_index + 1) : null,
      decreasedValue: canDown ? _label(_index - 1) : null,
      onIncrease: canUp ? () => _moveTo(_index + 1) : null,
      onDecrease: canDown ? () => _moveTo(_index - 1) : null,
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: SizedBox(
            height: OnboardingGoalWheel.height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: OnboardingGoalWheel._bandHeight,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s16),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(Radius.circular(8)),
                    border: Border.all(color: WellowColors.primary),
                  ),
                  child: Text(widget.unitLabel, style: WellowTextStyles.t6),
                ),
                GestureDetector(
                  // 위아래에 보이는 값을 눌러도 그 값으로 간다.
                  onTapUp: (details) {
                    final fromCenter = details.localPosition.dy - OnboardingGoalWheel.height / 2;
                    _moveTo(_index + (fromCenter / OnboardingGoalWheel._rowHeight).round());
                  },
                  child: ListWheelScrollView.useDelegate(
                    controller: _controller,
                    itemExtent: OnboardingGoalWheel._rowHeight,
                    // Figma처럼 휘지 않고 평평하게 보이게 한다.
                    diameterRatio: 100,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: _select,
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: widget.values.length,
                      builder: (context, index) => Center(
                        child: Text(
                          '${widget.values[index]}',
                          style: switch ((index - _index).abs()) {
                            0 => WellowTextStyles.t6,
                            1 => WellowTextStyles.b7.copyWith(
                              color: WellowColors.onSurfaceContainerHigh,
                            ),
                            _ => WellowTextStyles.b7.copyWith(
                              color: WellowColors.onSurfaceContainerMid,
                            ),
                          },
                        ),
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
