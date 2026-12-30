import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/my/data/my_profile.dart';

/// 서버에 `GET /v1/me`가 생기기 전까지는 [FakeMyRepository]를 쓴다.
final myRepositoryProvider = Provider<MyRepository>((ref) => FakeMyRepository());

abstract interface class MyRepository {
  Future<MyProfile> fetchProfile();
}

/// 서버가 생기기 전에 화면을 만들고 볼 수 있게 하는 가짜 저장소. Figma F7-01 예시 값을 쓴다.
class FakeMyRepository implements MyRepository {
  FakeMyRepository({MyProfile? profile}) : _profile = profile ?? sample;

  static final sample = MyProfile(
    callName: '조이',
    plan: Plan.plus,
    nextBillingDate: DateTime(2026, 12, 14),
    tone: WellyTone.friendly,
    callMinute: 22 * 60,
    souvenirCount: 4,
    isCalendarConnected: true,
  );

  final MyProfile _profile;

  @override
  Future<MyProfile> fetchProfile() async => _profile;
}
