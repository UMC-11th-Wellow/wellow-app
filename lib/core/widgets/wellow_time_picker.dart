import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `예약/전화 시각`. 웰리가 전화할 시각을 오전·오후, 시, 분 바퀴로 고른다.
/// 시와 분은 끝에서 처음으로 이어서 돈다. 시가 11과 12 사이를 넘으면 오전·오후도 함께 바뀐다
/// (오후 11시 다음은 자정, 오전 11시 다음은 정오). 바퀴가 멈추면 [onChanged]가 불린다.
///
/// 자정(오전 12:00)은 `TimeOfDay(hour: 0, minute: 0)`이다. 서버에 보낼 때는
/// `toCallMinute()`(core/network/call_minute.dart)로 바꾼다.
class WellowTimePicker extends StatelessWidget {
  const WellowTimePicker({
    required this.value,
    required this.onChanged,
    this.minuteInterval = 10,
    this.earliest,
    this.latest,
    super.key,
  }) : assert(60 % minuteInterval == 0, 'minuteInterval은 60의 약수여야 한다'),
       assert((earliest == null) == (latest == null), 'earliest와 latest는 함께 준다');

  /// 고른 시각. 분은 [minuteInterval]의 배수이고, 범위를 주면 그 안이어야 한다.
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  /// 고를 수 있는 처음과 마지막 시각(둘 다 포함). 주지 않으면 하루 내내 고를 수 있다.
  /// [latest]가 [earliest]보다 이르면 자정을 넘는 범위다. 전화 시각은
  /// `callTimeEarliest`(오전 6:00)~`callTimeLatest`(오전 12:00)를 준다.
  /// 바퀴에는 고를 수 있는 시각만 나온다. 이때 오전 시 바퀴는 12(자정), 6~11이고,
  /// 자정이면 분 바퀴는 00뿐이다. 오전·오후가 바뀌어 고를 수 없는 시각이 되면
  /// 가장 가까운 시각으로 옮긴다.
  final TimeOfDay? earliest;
  final TimeOfDay? latest;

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
    assert(_inRange(_minutesOf(value)), 'value($value)가 earliest~latest 범위 밖이다');
    final l10n = AppLocalizations.of(context);
    final period = value.period.index;
    // 시 칸은 0~11이고 0을 "12"로 보여 준다. TimeOfDay.hourOfPeriod는 정오·자정에 12를
    // 돌려줘서 칸 값으로 쓸 수 없다.
    final hour = value.hour % 12;
    final periods = [0, 1].where((p) => _hoursIn(p).isNotEmpty).toList();
    final hours = _hoursIn(period);
    final minutes = _minutesIn(period, hour);
    // 시 바퀴가 11 다음에 12로 이어질 때만 끝을 넘으면 오전·오후를 바꾼다.
    final flipsAtTwelve = periods.length == 2 && hours.first == 0 && hours.last == 11;
    // 오전·오후의 시 칸이 다르면(예: 오전 12, 6~11) 끝을 넘은 뒤의 칸이 바뀐 오전·오후의 시와
    // 맞지 않는다. 이때는 한 번에 많이 돌려도 11과 12 사이를 넘으면 12(또는 11)에서 멈춘다.
    final stopsAtTwelve =
        flipsAtTwelve && (hours.length != 12 || _hoursIn(1 - period).length != 12);

    void emit({int? period, int? hour, int? minute}) {
      final next = _closest(
        period ?? value.period.index,
        hour ?? value.hour % 12,
        minute ?? value.minute,
      );
      if (next != value) onChanged(next);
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
                    itemCount: periods.length,
                    looping: false,
                    selected: periods.indexOf(period),
                    labelOf: (i) => periods[i] == 0 ? l10n.timeAm : l10n.timePm,
                    onSelected: (i, _) => emit(period: periods[i]),
                  ),
                ),
                Expanded(
                  child: _Wheel(
                    semanticLabel: l10n.timePickerHour,
                    itemCount: hours.length,
                    // 12칸이 다 있거나 끝을 넘어 오전·오후가 바뀔 때만 끝에서 처음으로 돈다.
                    looping: hours.length == 12 || flipsAtTwelve,
                    stopAtEnd: stopsAtTwelve,
                    selected: hours.indexOf(hour),
                    labelOf: (i) => '${hours[i] == 0 ? 12 : hours[i]}',
                    // 끝을 홀수 번 넘었으면 11과 12 사이를 지난 것이다.
                    onSelected: (i, laps) => emit(
                      period: flipsAtTwelve && laps.isOdd ? 1 - period : null,
                      hour: hours[i],
                    ),
                  ),
                ),
                Expanded(
                  child: _Wheel(
                    semanticLabel: l10n.timePickerMinute,
                    itemCount: minutes.length,
                    looping: minutes.length == 60 ~/ minuteInterval,
                    selected: minutes.indexOf(value.minute),
                    labelOf: (i) => minutes[i].toString().padLeft(2, '0'),
                    onSelected: (i, _) => emit(minute: minutes[i]),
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

extension on WellowTimePicker {
  int _minutesOf(TimeOfDay t) => t.hour * 60 + t.minute;

  bool _inRange(int m) {
    final from = earliest, to = latest;
    if (from == null || to == null) return true;
    final a = _minutesOf(from), b = _minutesOf(to);
    return a <= b ? m >= a && m <= b : m >= a || m <= b;
  }

  bool _allows(int period, int hour, int minute) =>
      minute % minuteInterval == 0 && _inRange(period * 12 * 60 + hour * 60 + minute);

  /// [period](0 오전, 1 오후)에 고를 수 있는 시 칸(0~11).
  List<int> _hoursIn(int period) => [
    for (var h = 0; h < 12; h++)
      if (_minutesIn(period, h).isNotEmpty) h,
  ];

  /// [period]의 [hour]시에 고를 수 있는 분.
  List<int> _minutesIn(int period, int hour) => [
    for (var m = 0; m < 60; m += minuteInterval)
      if (_allows(period, hour, m)) m,
  ];

  /// 고를 수 있으면 그대로, 아니면 같은 시의 가장 가까운 분, 그것도 없으면 같은 오전·오후에서
  /// 가장 가까운 시각. 거리가 같으면 늦은 쪽(예: 오전 3:00 → 6:00).
  TimeOfDay _closest(int period, int hour, int minute) {
    TimeOfDay at(int h, int m) => TimeOfDay(hour: period * 12 + h, minute: m);
    if (_allows(period, hour, minute)) return at(hour, minute);
    final sameHour = _minutesIn(period, hour);
    if (sameHour.isNotEmpty) {
      return at(hour, _nearestOf(sameHour, minute));
    }
    final target = hour * 60 + minute;
    final options = [
      for (final h in _hoursIn(period))
        for (final m in _minutesIn(period, h)) h * 60 + m,
    ];
    final best = _nearestOf(options, target);
    return at(best ~/ 60, best % 60);
  }

  static int _nearestOf(List<int> sorted, int target) {
    var best = sorted.first;
    for (final v in sorted) {
      if ((v - target).abs() <= (best - target).abs()) best = v;
    }
    return best;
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
    this.stopAtEnd = false,
  });

  final String semanticLabel;
  final int itemCount;
  final bool looping;
  final int selected;
  final String Function(int index) labelOf;

  /// 멈춘 칸과, 지난번 멈춘 자리에서 끝을 몇 번 넘었는지(위로 넘으면 +, 아래로 넘으면 -).
  /// 돌지 않는 바퀴는 늘 0이다.
  final void Function(int index, int laps) onSelected;

  /// 도는 바퀴에서 한 번에 끝을 넘어 더 가지 않고 끝 바로 너머 칸(위로는 처음, 아래로는 마지막)에서 멈춘다.
  final bool stopAtEnd;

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

  // 마지막으로 멈춘 줄의 번호. 끝을 몇 번 넘었는지 셀 때 쓴다.
  late int _row = widget.selected;

  int _wrap(int i) => widget.looping ? i % widget.itemCount : i;
  int get _current => _wrap(_position.value.round());

  @override
  void didUpdateWidget(_Wheel old) {
    super.didUpdateWidget(old);
    // 다른 바퀴 때문에 칸 목록이 바뀌면(예: 자정이 되어 분이 00만 남음) 칸 번호가 달라지므로
    // 지금 값의 칸으로 바로 옮긴다.
    if (old.itemCount != widget.itemCount || old.looping != widget.looping) {
      _position.stop();
      _position.value = widget.selected.toDouble();
      _row = widget.selected;
      return;
    }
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
    _row = _nearest(widget.selected);
    _position.value = _row.toDouble();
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

  /// 몇 번째 바퀴인지. 0~n-1은 0, n~2n-1은 1, -n~-1은 -1이다.
  int _lap(int row) => (row - row % widget.itemCount) ~/ widget.itemCount;

  /// [target] 줄로 미끄러져 멈춘다. [notify]가 false이면 부모 값으로 돌아가는 것이라 알리지 않는다.
  Future<void> _settleTo(int target, {bool notify = true}) async {
    target = _clamp(target);
    if (notify && widget.looping && widget.stopAtEnd) {
      final n = widget.itemCount;
      final lap = _lap(_row);
      target = target.clamp(lap * n - 1, (lap + 1) * n);
    }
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
    final laps = _lap(target) - _lap(_row);
    _row = target;
    if (!notify) return;
    if (index != widget.selected || laps != 0) widget.onSelected(index, laps);
    // 부모가 값을 받지 않으면(고를 수 없는 시각 등) 다음 프레임에 부모 값으로 돌아간다.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || _dragging || _position.isAnimating) return;
        if (_current != widget.selected) _settleTo(_nearest(widget.selected), notify: false);
      })
      ..ensureVisualUpdate();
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
