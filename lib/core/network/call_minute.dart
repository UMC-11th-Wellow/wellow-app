import 'package:material_ui/material_ui.dart';

// API 명세서 1.3 "통화 시간(callMinute)": 자정부터 센 분, 360(06:00)~1440(24:00), 10분 단위.
// 범위를 벗어나면 서버가 400 INVALID_CALL_MINUTE로 거절한다.

/// 전화 시각으로 고를 수 있는 처음 시각(오전 6:00 = 360).
const callTimeEarliest = TimeOfDay(hour: 6, minute: 0);

/// 전화 시각으로 고를 수 있는 마지막 시각(오전 12:00 = 24:00 = 1440).
const callTimeLatest = TimeOfDay(hour: 0, minute: 0);

const _midnight = 24 * 60;

extension CallMinute on TimeOfDay {
  /// 서버에 보낼 callMinute. 자정은 0이 아니라 1440(24:00)이다.
  int toCallMinute() {
    final minutes = hour * 60 + minute;
    return minutes == 0 ? _midnight : minutes;
  }
}

/// 서버에서 받은 callMinute를 시각으로 바꾼다. 1440은 자정(오전 12:00)이다.
TimeOfDay timeOfDayFromCallMinute(int callMinute) {
  final minutes = callMinute % _midnight;
  return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}
