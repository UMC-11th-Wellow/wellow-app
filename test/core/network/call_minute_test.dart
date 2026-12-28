import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/network/call_minute.dart';

void main() {
  test('시각을 API 명세의 callMinute(자정부터 분)로 바꾼다', () {
    expect(const TimeOfDay(hour: 6, minute: 0).toCallMinute(), 360);
    expect(const TimeOfDay(hour: 22, minute: 30).toCallMinute(), 1350);
    expect(const TimeOfDay(hour: 23, minute: 50).toCallMinute(), 1430);
  });

  test('자정(오전 12:00)은 0이 아니라 24:00인 1440으로 보낸다', () {
    expect(const TimeOfDay(hour: 0, minute: 0).toCallMinute(), 1440);
  });

  test('callMinute를 시각으로 되돌린다. 1440은 자정이다', () {
    expect(timeOfDayFromCallMinute(360), const TimeOfDay(hour: 6, minute: 0));
    expect(timeOfDayFromCallMinute(1350), const TimeOfDay(hour: 22, minute: 30));
    expect(timeOfDayFromCallMinute(1440), const TimeOfDay(hour: 0, minute: 0));
  });

  test('전화 시각 범위는 API 명세대로 오전 6:00부터 자정까지다', () {
    expect(callTimeEarliest, const TimeOfDay(hour: 6, minute: 0));
    expect(callTimeLatest, const TimeOfDay(hour: 0, minute: 0));
  });
}
