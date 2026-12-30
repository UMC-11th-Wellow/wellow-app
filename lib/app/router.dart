import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wellow_app/features/home/home.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        // 소셜 로그인(F1-02)을 만들면 그 화면으로 바꾼다.
        builder: (context, state) => OnboardingSplashScreen(onDone: () => context.go('/')),
      ),
      GoRoute(
        path: '/',
        // 스플래시에서 전환 효과 없이 넘어온다(Figma F1-01).
        pageBuilder: (context, state) =>
            NoTransitionPage(key: state.pageKey, child: const HomeScreen()),
      ),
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
          // 루틴 설정(F1-08)을 만들면 그 화면으로 바꾼다.
          onNext: () => context.go('/'),
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
