import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/features/onboarding/onboarding.dart';

void main() {
  late int doneCount;

  Future<void> pump(WidgetTester tester) {
    doneCount = 0;
    return tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: OnboardingSplashScreen(onDone: () => doneCount++),
      ),
    );
  }

  for (final size in const [Size(320, 568), Size(360, 760), Size(840, 700)]) {
    testWidgets('너비 ${size.width.toInt()}에서 로고가 안전 영역과 상관없이 화면 정중앙에 있다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
      addTearDown(tester.view.reset);
      await pump(tester);
      expect(
        tester.getRect(find.byType(Image)),
        Rect.fromCenter(center: size.center(Offset.zero), width: 160, height: 110),
      );
    });
  }

  testWidgets('1.4초가 지나면 한 번 넘어간다', (tester) async {
    await pump(tester);
    await tester.pump(const Duration(milliseconds: 1399));
    expect(doneCount, 0);
    await tester.pump(const Duration(milliseconds: 1));
    expect(doneCount, 1);
    await tester.tapAt(const Offset(10, 10));
    expect(doneCount, 1);
  });

  testWidgets('화면 아무 곳이나 누르면 바로 넘어가고, 시간이 지나도 또 넘어가지 않는다', (tester) async {
    await pump(tester);
    await tester.tapAt(const Offset(10, 10));
    expect(doneCount, 1);
    await tester.pump(OnboardingSplashScreen.duration);
    expect(doneCount, 1);
  });

  testWidgets('화면이 먼저 사라지면 넘어가지 않는다', (tester) async {
    await pump(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(OnboardingSplashScreen.duration);
    expect(doneCount, 0);
  });

  testWidgets('VoiceOver가 로고를 앱 이름으로 읽는다', (tester) async {
    await pump(tester);
    expect(find.bySemanticsLabel('웰로우'), findsOneWidget);
  });
}
