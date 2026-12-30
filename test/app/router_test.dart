import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:wellow_app/app/router.dart';
import 'package:wellow_app/app/wellow_app.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

void main() {
  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final container = ProviderContainer();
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

  testWidgets('영역 고르기로 바로 들어와 뒤로 가면 첫 화면으로 간다', (tester) async {
    final router = await pumpApp(tester);
    router.go('/onboarding/category');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/');
  });
}
