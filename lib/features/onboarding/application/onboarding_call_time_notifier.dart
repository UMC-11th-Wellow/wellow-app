import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/call_minute.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_name_notifier.dart';

/// 웰리가 매일 전화할 시각. 온보딩 동안만 기억한다.
final onboardingCallTimeProvider = NotifierProvider<OnboardingCallTimeNotifier, TimeOfDay>(
  OnboardingCallTimeNotifier.new,
);

class OnboardingCallTimeNotifier extends Notifier<TimeOfDay> {
  /// 서버의 처음 값(22:00)과 같다.
  @override
  TimeOfDay build() => const TimeOfDay(hour: 22, minute: 0);

  void set(TimeOfDay time) => state = time;
}

/// 온보딩에서 정한 내 정보를 저장하고 온보딩을 마친다. 값은 저장하는 중인지다.
final onboardingFinishProvider = NotifierProvider<OnboardingFinishNotifier, bool>(
  OnboardingFinishNotifier.new,
);

class OnboardingFinishNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// 실패하면 `ApiException`을 던진다. 이미 저장하는 중이면 바로 끝난다.
  Future<void> finish() async {
    if (state) return;
    state = true;
    try {
      await ref
          .read(apiClientProvider)
          .patch(
            '/me',
            body: {
              // 이름을 건너뛰었으면 보내지 않는다. 로그인(F1-02)을 만들면 그때 받은 이름을 대신 보낸다.
              'callName': ?ref.read(onboardingNameProvider),
              'callMinute': ref.read(onboardingCallTimeProvider).toCallMinute(),
              'completeOnboarding': true,
            },
          );
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
