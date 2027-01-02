import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/router.dart';
import 'package:wellow_app/app/wellow_app.dart';
import 'package:wellow_app/app/wellow_tab_bar.dart';
import 'package:wellow_app/core/network/api_client.dart';
import 'package:wellow_app/core/network/mock_api.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';
import 'package:wellow_app/features/home/home.dart';
import 'package:wellow_app/features/my/my.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';
import 'package:wellow_app/features/routine/presentation/routine_check_button.dart';
import 'package:wellow_app/features/routine/routine.dart';

void main() {
  Future<GoRouter> pumpApp(WidgetTester tester, {ApiClient? api}) async {
    final container = ProviderContainer(
      overrides: [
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
        if (api != null) apiClientProvider.overrideWithValue(api),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const WellowApp()),
    );
    return container.read(routerProvider);
  }

  testWidgets('앱을 켜면 스플래시가 나오고, 첫 화면으로 넘어간 뒤에는 돌아가지 않는다', (tester) async {
    final router = await pumpApp(tester);
    expect(router.state.uri.path, '/splash');
    await tester.pump(OnboardingSplashScreen.duration);
    // 전환 효과가 없어 바로 다음 장면에서 스플래시가 사라진다.
    await tester.pump();
    expect(router.state.uri.path, '/');
    expect(router.canPop(), isFalse);
    expect(find.byType(OnboardingSplashScreen), findsNothing);
  });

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

  testWidgets('마이 탭을 누르면 마이 화면이 나오고, 이름 바꾸기는 탭 바를 덮는다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(WellowTabBar), matching: find.text('MY')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, MyScreen.path);
    expect(find.byType(MyScreen), findsOneWidget);

    await tester.tap(find.text('부르는 이름'));
    await tester.pumpAndSettle();
    expect(find.byType(CallNameScreen), findsOneWidget);
    expect(find.byType(WellowTabBar), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(MyScreen), findsOneWidget);
    expect(find.byType(WellowTabBar), findsOneWidget);
  });

  testWidgets('탭을 누르면 화면이 바뀌고, 온보딩에서는 탭 바가 보이지 않는다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/');
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.tap(find.text('루틴'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/routines');
    expect(find.byType(RoutineTodayScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
    expect(find.byType(HomeScreen), findsOneWidget);

    router.go('/onboarding/name');
    await tester.pumpAndSettle();
    expect(find.byType(WellowTabBar), findsNothing);
  });

  testWidgets('다른 탭이나 위에 열린 화면에서 루틴 탭으로 돌아오면 목록을 새로 불러온다', (tester) async {
    var requestCount = 0;
    final mock = createMockApi();
    final router = await pumpApp(
      tester,
      api: ApiClient(
        MockClient((request) async {
          if (request.method == 'GET' && request.url.path == '/v1/routines') requestCount++;
          return http.Response.fromStream(
            await mock.send(http.Request(request.method, request.url)..body = request.body),
          );
        }),
        baseUrl: 'https://mock.invalid/v1',
      ),
    );
    router.go('/routines');
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(requestCount, 1);

    await tester.tap(find.text('홈'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(requestCount, 1);

    await tester.tap(find.text('루틴'));
    await tester.pump();
    // 새로 불러오는 동안에도 보던 목록이 남아 있다.
    expect(find.byType(RoutineCheckButton), findsWidgets);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(requestCount, 2);

    unawaited(router.push(CallNameScreen.path));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    router.pop();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(requestCount, 3);
  });

  testWidgets('아직 화면이 없는 탭은 눌러도 그대로다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.text('기록'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });

  testWidgets('결과 고르기 시트를 열면 탭 바까지 덮여 탭을 누를 수 없다', (tester) async {
    final router = await pumpApp(
      tester,
      api: ApiClient(createMockApi(), baseUrl: 'https://mock.invalid/v1'),
    );
    router.go('/routines');
    // 스플래시를 먼저 치워야 시간이 지나도 홈으로 가지 않는다.
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byType(RoutineCheckButton).first);
    await tester.pumpAndSettle();
    expect(find.text('못 했어요'), findsOneWidget);
    expect(find.text('홈').hitTestable(), findsNothing);
  });
}
