/// 웰리 말투 3가지. F1-05, F7-03에서 고른다.
enum WellyTone { friendly, gentle, strict }

/// 요금제. 체험은 플러스 기능을 쓰지만 결제는 하지 않은 상태다.
enum Plan { free, trial, plus }

/// F7-01 마이 화면에 보이는 내 정보. `GET /v1/me` 응답에서 마이 화면이 쓰는 것만 담는다.
///
/// 서버를 붙이면 [MyRepository]에서 응답 JSON을 이 모델로 바꾼다. 필드 이름이 다른 것은
/// 각 필드 설명에 응답 필드 이름을 적었다.
class MyProfile {
  const MyProfile({
    required this.callName,
    required this.plan,
    required this.nextBillingDate,
    required this.tone,
    required this.callMinute,
    required this.souvenirCount,
    required this.isCalendarConnected,
  });

  /// 웰리가 부르는 이름. null이면 이름 없이 대화한다(정책서 POL-10).
  final String? callName;
  final Plan plan;

  /// 자동 갱신되는 구독의 다음 결제일(`nextBillingAt`). 해지 예정이거나 구독이 없으면 null이다.
  final DateTime? nextBillingDate;
  final WellyTone tone;

  /// 통화 시간. 자정부터 센 분(360~1440, API 명세 1.3절).
  final int callMinute;
  final int souvenirCount;

  /// 캘린더 연결 동의가 있는지(`calendarConsentGranted`).
  final bool isCalendarConnected;

  /// 이름을 비울 수 있도록 [callName]은 값을 돌려주는 함수로 받는다.
  MyProfile copyWith({String? Function()? callName}) => MyProfile(
    callName: callName == null ? this.callName : callName(),
    plan: plan,
    nextBillingDate: nextBillingDate,
    tone: tone,
    callMinute: callMinute,
    souvenirCount: souvenirCount,
    isCalendarConnected: isCalendarConnected,
  );
}
