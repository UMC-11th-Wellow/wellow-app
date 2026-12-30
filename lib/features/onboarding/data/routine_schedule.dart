/// 루틴을 하는 시간대. 이름은 서버의 `timeSlot` 값과 같고, 순서는 화면에 놓이는 순서다.
enum TimeSlot { morning, afternoon, evening, night, any }

/// 요일. 순서는 화면에 놓이는 순서(월요일부터)이고, [bit]는 서버 `daysOfWeek`의 자리다.
enum Weekday {
  monday(2),
  tuesday(4),
  wednesday(8),
  thursday(16),
  friday(32),
  saturday(64),
  sunday(1);

  const Weekday(this.bit);

  final int bit;

  static const everyday = {monday, tuesday, wednesday, thursday, friday, saturday, sunday};
  static const weekdays = {monday, tuesday, wednesday, thursday, friday};
  static const weekend = {saturday, sunday};

  static int toMask(Set<Weekday> days) => days.fold(0, (mask, day) => mask | day.bit);
}
