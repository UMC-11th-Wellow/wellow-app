import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wellow_app/features/onboarding/application/onboarding_categories_notifier.dart';
import 'package:wellow_app/features/onboarding/data/routine_catalog.dart';

/// 온보딩에서 시작하기로 고른 루틴.
sealed class OnboardingRoutine {
  const OnboardingRoutine();

  String get name;
}

class OnboardingCatalogRoutine extends OnboardingRoutine {
  const OnboardingCatalogRoutine(this.routine);

  final CatalogRoutine routine;

  @override
  String get name => routine.name;
}

/// 직접 쓴 루틴. 영역은 정하지 않는다(서버에서 미분류).
class OnboardingCustomRoutine extends OnboardingRoutine {
  const OnboardingCustomRoutine(this.name);

  @override
  final String name;
}

/// 고른 순서대로 기억한다. 온보딩 동안만 기억하고, 서버 저장은 루틴 설정(F1-08)에서 한다.
final onboardingRoutinesProvider =
    NotifierProvider<OnboardingRoutinesNotifier, List<OnboardingRoutine>>(
      OnboardingRoutinesNotifier.new,
    );

class OnboardingRoutinesNotifier extends Notifier<List<OnboardingRoutine>> {
  /// 추천과 직접 입력을 합친 수.
  static const maxCount = 2;
  static const maxNameLength = 16;

  @override
  List<OnboardingRoutine> build() {
    // 돌아가서 영역을 바꾸면 화면에 더는 보이지 않는 추천 루틴을 뺀다.
    final categories = ref.watch(onboardingCategoriesProvider);
    return [
      for (final selected in stateOrNull ?? const <OnboardingRoutine>[])
        if (selected is! OnboardingCatalogRoutine || categories.contains(selected.routine.category))
          selected,
    ];
  }

  /// 추천 루틴을 고르거나 푼다. 이미 [maxCount]개를 골랐으면 새로 고르지 않는다.
  void toggle(CatalogRoutine routine) {
    final rest = [
      for (final selected in state)
        if (selected is! OnboardingCatalogRoutine || selected.routine.code != routine.code)
          selected,
    ];
    if (rest.length < state.length) {
      state = rest;
    } else if (state.length < maxCount) {
      state = [...state, OnboardingCatalogRoutine(routine)];
    }
  }

  void addCustom(String input) {
    // 한글을 조합하는 중에는 입력칸이 한 글자 더 받을 수 있어 여기서 다시 자른다.
    final name = input.trim().characters.take(maxNameLength).toString().trim();
    if (name.isEmpty || state.length >= maxCount) return;
    state = [...state, OnboardingCustomRoutine(name)];
  }

  void clear() => state = const [];

  void removeCustom(OnboardingCustomRoutine routine) {
    // 이름이 같은 루틴이 둘일 수 있어 누른 것만 지운다.
    state = [
      for (final selected in state)
        if (!identical(selected, routine)) selected,
    ];
  }
}
