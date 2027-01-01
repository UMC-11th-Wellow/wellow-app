import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wellow_app/features/home/home.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';
import 'package:wellow_app/features/routine/routine.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/onboarding/name',
        builder: (context, state) => OnboardingNameScreen(
          // 이 주소로 바로 들어오면 돌아갈 화면이 없으므로 첫 화면으로 보낸다.
          onBack: () => context.canPop() ? context.pop() : context.go('/'),
          // 말투 고르기(F1-05)를 만들면 그 화면으로 바꾼다.
          onNext: () => context.go('/'),
        ),
      ),
      GoRoute(
        path: '/onboarding/category',
        builder: (context, state) => OnboardingCategoryScreen(
          // 이 주소로 바로 들어오면 돌아갈 화면이 없으므로 첫 화면으로 보낸다.
          onBack: () => context.canPop() ? context.pop() : context.go('/'),
          onNext: () => context.push('/onboarding/routine'),
        ),
      ),
      GoRoute(
        path: '/onboarding/routine',
        builder: (context, state) => OnboardingRoutineScreen(
          onBack: () => context.canPop() ? context.pop() : context.go('/'),
          onNext: () => context.push('/onboarding/routine/setting/0'),
        ),
      ),
      GoRoute(
        // index는 고른 루틴 가운데 몇 번째인지(0부터).
        path: '/onboarding/routine/setting/:index',
        redirect: (context, state) {
          final index = int.tryParse(state.pathParameters['index'] ?? '');
          final count = ref.read(onboardingRoutinesProvider).length;
          return index == null || index < 0 || index >= count ? '/onboarding/routine' : null;
        },
        builder: (context, state) {
          final index = int.parse(state.pathParameters['index'] ?? '0');
          return OnboardingRoutineSettingScreen(
            index: index,
            onBack: () => context.canPop() ? context.pop() : context.go('/'),
            onNext: () => context.push('/onboarding/routine/setting/${index + 1}'),
            // 통화 시간(F1-09)을 만들면 그 화면으로 바꾼다.
            onDone: () => context.go('/'),
          );
        },
      ),
      GoRoute(
        // 하단 탭 바를 만들면 루틴 탭으로 옮긴다.
        path: '/routines',
        // 루틴 만들기(F3-02)를 만들면 onAdd에서 그 화면을 연다. 그 전에는 추가 버튼을 꺼 둔다.
        builder: (context, state) => const RoutineTodayScreen(onAdd: null),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
