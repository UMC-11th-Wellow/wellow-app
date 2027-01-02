import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_call_time_notifier.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_categories_notifier.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_name_notifier.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routine_settings_notifier.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_routines_notifier.dart';

/// 온보딩에서 정한 값을 모두 지운다. 다른 계정으로 로그인했을 때 앞 계정의 값이 남지 않게 한다.
void resetOnboarding(Ref ref) {
  // 다시 만들어도 직접 쓴 루틴은 남으므로 따로 지운다.
  ref.read(onboardingRoutinesProvider.notifier).clear();
  ref
    ..invalidate(onboardingNameProvider)
    ..invalidate(onboardingCategoriesProvider)
    ..invalidate(onboardingRoutineSaveProvider)
    ..invalidate(onboardingCallTimeProvider)
    ..invalidate(onboardingFinishProvider);
}
