import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 루틴 영역. 이름은 서버의 루틴 분류 코드(`body`, `mind` …)와 같고, 순서는 화면에 놓이는 순서다.
enum RoutineCategory { body, mind, sleep, relationship, hobby, space }

/// 온보딩에서 고른 영역. 다음 화면(F1-07)의 추천 루틴을 고르는 데 쓴다.
/// 온보딩 동안만 기억하고 서버로 보내지 않는다.
final onboardingCategoriesProvider =
    NotifierProvider<OnboardingCategoriesNotifier, Set<RoutineCategory>>(
      OnboardingCategoriesNotifier.new,
    );

class OnboardingCategoriesNotifier extends Notifier<Set<RoutineCategory>> {
  static const maxCount = 2;

  @override
  Set<RoutineCategory> build() => const {};

  /// 고르거나 푼다. 이미 [maxCount]개를 골랐으면 새로 고르지 않는다.
  void toggle(RoutineCategory category) {
    if (state.contains(category)) {
      state = {...state}..remove(category);
    } else if (state.length < maxCount) {
      state = {...state, category};
    }
  }
}
