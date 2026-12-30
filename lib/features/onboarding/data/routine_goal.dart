/// 하루 목표를 재는 방식. 이름은 서버의 `unit` 값과 같다.
enum RoutineUnit {
  time,
  count,
  check,
  amount,
  start;

  /// 목표가 하나로 정해져 있어 고를 값이 없는지. 서버는 `check`의 목표를 화면에 보이지 않게 한다.
  bool get isFixed => this == check || this == start;
}

/// 하루 목표. 예: 10분, 1잔.
class RoutineGoal {
  const RoutineGoal({required this.unit, required this.target, this.unitLabel});

  /// 직접 입력한 루틴이 처음 갖는 목표.
  static const initialCustom = RoutineGoal(unit: RoutineUnit.count, target: 1);

  final RoutineUnit unit;
  final int target;

  /// 추천 루틴에 서버가 붙인 단위(분, 잔 …). 직접 입력한 루틴은 서버가 저장할 때 정하므로 null이다.
  final String? unitLabel;

  RoutineGoal withTarget(int target) =>
      RoutineGoal(unit: unit, target: target, unitLabel: unitLabel);

  /// 바퀴에 놓을 값. Figma처럼 시간은 5분씩, 나머지는 1씩이고, 지금 값이 그 사이에 있으면 끼워 넣는다.
  /// 서버에 위쪽 한계가 없어 끝 값(120분, 30)은 앱에서 정했다.
  List<int> get choices {
    final step = unit == RoutineUnit.time ? 5 : 1;
    final max = unit == RoutineUnit.time ? 120 : 30;
    return {for (var value = step; value <= max; value += step) value, target}.toList()..sort();
  }
}
