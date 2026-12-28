import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `예약/전화 시각`. 웰리가 전화할 시각을 오전·오후, 시, 분 바퀴로 고른다.
/// 시와 분은 끝에서 처음으로 이어서 돈다. 바퀴가 멈추면 [onChanged]가 불린다.
class WellowTimePicker extends StatelessWidget {
  const WellowTimePicker({
    required this.value,
    required this.onChanged,
    this.minuteInterval = 10,
    super.key,
  }) : assert(60 % minuteInterval == 0, 'minuteInterval은 60의 약수여야 한다');

  /// 고른 시각. 분은 [minuteInterval]의 배수여야 한다.
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  /// 분 바퀴의 간격. Figma는 10분.
  final int minuteInterval;

  static const double height = _Wheel.height;

  @override
  Widget build(BuildContext context) {
    // 간격에 맞지 않는 분을 받으면 바퀴가 다른 분을 보여 주고 그 값을 다시 보내게 되므로 막는다.
    assert(
      value.minute % minuteInterval == 0,
      'value의 분(${value.minute})은 minuteInterval($minuteInterval)의 배수여야 한다',
    );
    final l10n = AppLocalizations.of(context);
    final minuteIndex = value.minute ~/ minuteInterval;
    // 시 바퀴는 0~11칸이고 0칸을 "12"로 보여 준다. TimeOfDay.hourOfPeriod는 정오·자정에 12를
    // 돌려줘서 칸 번호로 쓸 수 없다.
    final hourIndex = value.hour % 12;

    void emit({int? period, int? hour, int? minute}) {
      final p = period ?? value.period.index;
      final h = hour ?? hourIndex;
      final m = minute ?? minuteIndex * minuteInterval;
      onChanged(TimeOfDay(hour: p * 12 + h, minute: m));
    }

    // 바퀴 숫자는 글자 크기 설정을 따르지 않는다(iOS 시각 고르기와 같다).
    // 대신 VoiceOver에서 칸마다 위아래로 쓸어 값을 바꿀 수 있다.
    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: _Wheel.bandTop,
              height: _Wheel.bandHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WellowColors.primaryLow,
                  borderRadius: BorderRadius.all(Radius.circular(18)),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _Wheel(
                    semanticLabel: l10n.timePickerPeriod,
                    itemCount: 2,
                    looping: false,
                    selected: value.period.index,
                    labelOf: (i) => i == 0 ? l10n.timeAm : l10n.timePm,
                    onSelected: (i) => emit(period: i),
                  ),
                ),
                Expanded(
                  child: _Wheel(
                    semanticLabel: l10n.timePickerHour,
                    itemCount: 12,
                    looping: true,
                    selected: hourIndex,
                    labelOf: (i) => '${i == 0 ? 12 : i}',
                    onSelected: (i) => emit(hour: i),
                  ),
                ),
                Expanded(
                  child: _Wheel(
                    semanticLabel: l10n.timePickerMinute,
                    itemCount: 60 ~/ minuteInterval,
                    looping: true,
                    selected: minuteIndex,
                    labelOf: (i) => (i * minuteInterval).toString().padLeft(2, '0'),
                    onSelected: (i) => emit(minute: i * minuteInterval),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 바퀴 한 칸. 가운데 줄(60)은 굵고 크게, 위아래 줄(36)은 작고 흐리게 그린다.
class _Wheel extends StatefulWidget {
  const _Wheel({
    required this.semanticLabel,
    required this.itemCount,
    required this.looping,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final String semanticLabel;
  final int itemCount;
  final bool looping;
  final int selected;
  final String Function(int index) labelOf;
  final ValueChanged<int> onSelected;

  static const double rowHeight = 36;
  static const double selectedHeight = 60;
  static const double height = rowHeight * 4 + selectedHeight;
  // Figma `선택 밴드`: 가운데 줄 안쪽에 위 74, 높이 56.
  static const double bandTop = 74;
  static const double bandHeight = 56;

  @override
  State<_Wheel> createState() => _WheelState();
}

class _WheelState extends State<_Wheel> with SingleTickerProviderStateMixin {
  // 가운데에 온 줄의 번호(소수 포함). 돌아가는 바퀴는 범위를 넘어 계속 커지거나 작아진다.
  // vsync에 this, 처음 값에 widget.selected가 필요한데 필드를 선언할 때는 둘 다 쓸 수 없어 late로 만든다.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.selected.toDouble(),
  )..addListener(() => setState(() {}));

  bool _dragging = false;

  int _wrap(int i) => widget.looping ? i % widget.itemCount : i;
  int get _current => _wrap(_position.value.round());

  @override
  void didUpdateWidget(_Wheel old) {
    super.didUpdateWidget(old);
    // 손가락으로 끄는 중에는 손가락을 따른다.
    if (_dragging) return;
    if (_position.isAnimating) {
      if (old.selected == widget.selected) return;
      // 도는 중에 부모가 값을 바꾸면 바퀴를 멈추고 부모 값을 따른다.
      // 멈춘(canceled) 애니메이션은 끝나지 않으므로 _settleTo가 옛 값을 보내지 않는다.
      _position.stop();
    } else if (_current == widget.selected) {
      return;
    }
    _position.value = _nearest(widget.selected).toDouble();
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  /// 지금 자리에서 가장 가까운, [index]를 가리키는 줄 번호.
  int _nearest(int index) {
    if (!widget.looping) return index;
    final n = widget.itemCount;
    final base = _position.value.round();
    final diff = ((index - base) % n + n) % n;
    return diff <= n / 2 ? base + diff : base + diff - n;
  }

  int _clamp(int target) => widget.looping ? target : target.clamp(0, widget.itemCount - 1);

  Future<void> _settleTo(int target) async {
    target = _clamp(target);
    // iOS "동작 줄이기"를 켠 사람에게는 미끄러지지 않고 바로 멈춘다.
    if (MediaQuery.disableAnimationsOf(context)) {
      _position.value = target.toDouble();
    } else {
      await _position.animateTo(
        target.toDouble(),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
      if (!mounted) return;
    }
    final index = _wrap(target);
    if (index != widget.selected) widget.onSelected(index);
  }

  void _step(int by) => _settleTo(_position.value.round() + by);

  /// 가운데에서 [d]줄 떨어진 줄의 세로 중심.
  static double _centerY(double d) {
    const mid = _Wheel.height / 2;
    const first = (_Wheel.selectedHeight + _Wheel.rowHeight) / 2;
    final a = d.abs();
    final offset = a <= 1 ? a * first : first + (a - 1) * _Wheel.rowHeight;
    return mid + offset * d.sign;
  }

  static double _opacity(double d) {
    final a = d.abs();
    if (a <= 1) return 1 - 0.5 * a;
    if (a <= 2) return 0.5 - 0.22 * (a - 1);
    return math.max(0, 0.28 * (3 - a));
  }

  @override
  Widget build(BuildContext context) {
    final selectedStyle = WellowTextStyles.titleUi30Bold.copyWith(color: WellowColors.onSurface);
    final otherStyle = WellowTextStyles.titleUi19Regular.copyWith(
      color: WellowColors.onSurfaceContainerHighest,
    );
    final center = _position.value;
    final first = center.floor() - 3;

    final canUp = widget.looping || _current < widget.itemCount - 1;
    final canDown = widget.looping || _current > 0;

    return Semantics(
      label: widget.semanticLabel,
      value: widget.labelOf(_current),
      increasedValue: canUp ? widget.labelOf(_wrap(_current + 1)) : null,
      decreasedValue: canDown ? widget.labelOf(_wrap(_current - 1)) : null,
      onIncrease: canUp ? () => _step(1) : null,
      onDecrease: canDown ? () => _step(-1) : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) {
            _dragging = true;
            _position.stop();
          },
          onVerticalDragUpdate: (details) {
            _position.value -= details.delta.dy / _Wheel.rowHeight;
          },
          onVerticalDragEnd: (details) {
            _dragging = false;
            final fling = details.velocity.pixelsPerSecond.dy / _Wheel.rowHeight * 0.15;
            _settleTo((_position.value - fling).round());
          },
          onTapUp: (details) {
            final y = details.localPosition.dy;
            var best = 0;
            for (var d = -2; d <= 2; d++) {
              if ((_centerY(d.toDouble()) - y).abs() < (_centerY(best.toDouble()) - y).abs()) {
                best = d;
              }
            }
            _step(best);
          },
          child: ClipRect(
            child: Stack(
              children: [
                for (var i = first; i <= first + 7; i++)
                  if (widget.looping || (i >= 0 && i < widget.itemCount))
                    _buildRow(i, i - center, selectedStyle, otherStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(int i, double d, TextStyle selectedStyle, TextStyle otherStyle) {
    final t = d.abs().clamp(0.0, 1.0);
    // lerp는 두 스타일이 모두 null일 때만 null을 돌려준다. 여기서는 둘 다 있으니 null이 아니다.
    final style = TextStyle.lerp(selectedStyle, otherStyle, t)!;
    const box = _Wheel.selectedHeight;
    return Positioned(
      left: 0,
      right: 0,
      top: _centerY(d) - box / 2,
      height: box,
      child: Opacity(
        opacity: _opacity(d),
        child: Center(child: Text(widget.labelOf(_wrap(i)), maxLines: 1, style: style)),
      ),
    );
  }
}
