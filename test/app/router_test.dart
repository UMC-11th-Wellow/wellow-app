import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/router.dart';
import 'package:wellow_app/app/wellow_app.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/auth_token_store.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/auth/auth.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';
import 'package:wellow_app/features/routine/routine.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  Future<GoRouter> pumpApp(WidgetTester tester, {ApiClient? api}) async {
    final container = ProviderContainer(
      overrides: [
        if (api != null) apiClientProvider.overrideWithValue(api),
        routineCatalogProvider.overrideWith(
          (ref) => const [
            CatalogRoutine(
              code: 'meditation',
              category: RoutineCategory.mind,
              name: '명상',
              goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
            ),
          ],
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const WellowApp()),
    );
    return container.read(routerProvider);
  }

  for (final isLoggedIn in [false, true]) {
    final next = isLoggedIn ? '/' : LoginScreen.path;
    testWidgets('로그인${isLoggedIn ? '했' : '하지 않았'}으면 스플래시 뒤에 $next 로 가고 돌아가지 않는다', (tester) async {
      if (isLoggedIn) {
        FlutterSecureStorage.setMockInitialValues({
          'authTokens': '{"accessToken":"a","refreshToken":"r"}',
        });
      }
      final router = await pumpApp(tester);
      expect(router.state.uri.path, '/splash');
      await tester.pump(OnboardingSplashScreen.duration);
      // 전환 효과가 없어 토큰을 읽고 나면 바로 스플래시가 사라진다.
      await tester.pump();
      expect(router.state.uri.path, next);
      expect(router.canPop(), isFalse);
      expect(find.byType(OnboardingSplashScreen), findsNothing);
    });
  }

  testWidgets('로그인이 끊기면 어느 화면에서든 로그인 화면으로 간다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/onboarding/category');
    await tester.pumpAndSettle();
    await tester.runAsync(
      ProviderScope.containerOf(tester.element(find.byType(WellowApp)))
          .read(authTokenStoreProvider)
          .signOut,
    );
    await tester.pumpAndSettle();
    expect(router.state.uri.path, LoginScreen.path);
  });

  for (final isSameUser in [true, false]) {
    testWidgets('온보딩 도중 ${isSameUser ? '같은' : '다른'} 계정으로 다시 로그인하면 정한 값이 '
        '${isSameUser ? '남는다' : '모두 지워진다'}', (tester) async {
      final created = <Object?>[];
      final router = await pumpApp(
        tester,
        api: ApiClient(
          MockClient((request) async {
            if (request.method == 'POST') created.add(jsonDecode(request.body));
            return http.Response(
              jsonEncode({
                'isSuccess': true,
                'code': 'OK',
                'message': '',
                'result': {'id': 'routine-${created.length}'},
              }),
              200,
            );
          }),
          baseUrl: 'https://example.com/v1',
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(WellowApp)));
      const meditation = CatalogRoutine(
        code: 'meditation',
        category: RoutineCategory.mind,
        name: '명상',
        goal: RoutineGoal(unit: RoutineUnit.time, target: 10, unitLabel: '분'),
      );
      Future<void> login(String userId) async {
        router.go(LoginScreen.path);
        await tester.pumpAndSettle();
        tester
            .widget<LoginScreen>(find.byType(LoginScreen))
            .onDone(
              LoginResult(
                userId: userId,
                tokens: const AuthTokens(accessToken: 'a', refreshToken: 'r'),
                requiresConsents: false,
                isOnboarded: false,
                suggestedCallName: null,
              ),
            );
        await tester.pumpAndSettle();
      }

      await login('a');
      container.read(onboardingNameProvider.notifier).save('조이');
      container.read(onboardingCategoriesProvider.notifier).toggle(RoutineCategory.mind);
      container.read(onboardingRoutinesProvider.notifier)
        ..toggle(meditation)
        ..addCustom('산책');
      container.read(onboardingCallTimeProvider.notifier).set(const TimeOfDay(hour: 7, minute: 0));
      await container.read(onboardingRoutineSaveProvider.notifier).save();
      expect(created, hasLength(2));

      await login(isSameUser ? 'a' : 'b');
      expect(router.state.uri.path, '/onboarding/name');
      expect(container.read(onboardingNameProvider), isSameUser ? '조이' : null);
      expect(container.read(onboardingCategoriesProvider), hasLength(isSameUser ? 1 : 0));
      expect(container.read(onboardingRoutinesProvider), hasLength(isSameUser ? 2 : 0));
      expect(container.read(onboardingRoutineSettingsProvider), hasLength(isSameUser ? 2 : 0));
      expect(container.read(onboardingCallTimeProvider).hour, isSameUser ? 7 : 22);

      // 앞 계정이 이미 저장한 루틴을 골라도 새 계정에 새로 만든다.
      if (!isSameUser) {
        container.read(onboardingCategoriesProvider.notifier).toggle(RoutineCategory.mind);
        container.read(onboardingRoutinesProvider.notifier).toggle(meditation);
      }
      await container.read(onboardingRoutineSaveProvider.notifier).save();
      expect(created, hasLength(isSameUser ? 2 : 3));
    });
  }

  testWidgets('이름 입력으로 바로 들어와 뒤로 가면 첫 화면으로 간다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/onboarding/name');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });

  testWidgets('통화 시간으로 바로 들어와 뒤로 가면 첫 화면으로 간다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/onboarding/call-time');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });

  testWidgets('영역 고르기로 바로 들어와 뒤로 가면 첫 화면으로 간다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/onboarding/category');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });

  testWidgets('영역을 고르고 다음을 누르면 루틴 고르기로 가고, 돌아오면 고른 영역이 남아 있다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/onboarding/category');
    await tester.pumpAndSettle();
    await tester.tap(find.text('마음'));
    await tester.pump();
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/onboarding/routine');
    expect(find.text('명상'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/onboarding/category');
    expect(tester.widget<WellowButton>(find.byType(WellowButton)).onPressed, isNotNull);
  });

  testWidgets('고른 루틴이 없는데 루틴 설정으로 들어오면 루틴 고르기로 보낸다', (tester) async {
    final router = await pumpApp(tester);
    for (final index in ['0', '-1', 'a']) {
      router.go('/onboarding/routine/setting/$index');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/onboarding/routine');
    }
  });

  testWidgets('고른 루틴마다 설정 화면이 이어지고, 돌아가면 정한 값이 남아 있다', (tester) async {
    final router = await pumpApp(tester);
    ProviderScope.containerOf(tester.element(find.byType(WellowApp)))
      ..read(onboardingRoutinesProvider.notifier).addCustom('비타민 챙기기')
      ..read(onboardingRoutinesProvider.notifier).addCustom('기타 연습');
    router.go('/onboarding/routine');
    await tester.pumpAndSettle();
    await tester.tap(find.text('다음 (2/2)'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/onboarding/routine/setting/0');

    await tester.tap(find.text('시간대'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저녁'));
    await tester.pump();
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('다음'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/onboarding/routine/setting/1');
    expect(find.textContaining('기타 연습'), findsOneWidget);
    expect(find.text('저녁'), findsNothing);

    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('비타민 챙기기'), findsOneWidget);
    expect(find.text('저녁'), findsOneWidget);
  });

  testWidgets('루틴 주소로 들어가면 오늘의 루틴이 나온다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/routines');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(RoutineTodayScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
