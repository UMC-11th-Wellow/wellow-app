import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_goal_stepper.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    String value = '10분',
    VoidCallback? onDecrease,
    VoidCallback? onIncrease,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: WellowGoalStepper(
              valueLabel: value,
              onDecrease: onDecrease,
              onIncrease: onIncrease,
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('− + 를 누르면 각각 콜백이 불린다', (tester) async {
    var down = 0, up = 0;
    await pump(tester, onDecrease: () => down++, onIncrease: () => up++);
    await tester.tap(find.bySemanticsLabel('줄이기'));
    await tester.tap(find.bySemanticsLabel('늘리기'));
    await tester.tap(find.bySemanticsLabel('늘리기'));
    expect((down, up), (1, 2));
  });

  testWidgets('VoiceOver로 위아래로 쓸어 값을 바꿀 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    var down = 0, up = 0;
    await pump(tester, onDecrease: () => down++, onIncrease: () => up++);
    final node = tester.getSemantics(find.bySemanticsLabel('10분'));
    node.owner!.performAction(node.id, SemanticsAction.increase);
    node.owner!.performAction(node.id, SemanticsAction.decrease);
    expect((down, up), (1, 1));
    handle.dispose();
  });

  testWidgets('더 줄일 수 없으면 − 버튼은 비활성으로 읽힌다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, onIncrease: () {});
    expect(
      tester.getSemantics(find.bySemanticsLabel('줄이기')),
      matchesSemantics(label: '줄이기', isButton: true, hasEnabledState: true),
    );
    handle.dispose();
  });

  testWidgets('Figma처럼 높이 82, 누르는 영역은 44 이상이다', (tester) async {
    await pump(tester, onDecrease: () {}, onIncrease: () {});
    expect(tester.getSize(find.byType(WellowGoalStepper)).height, 82);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, value: '1시간 30분', onDecrease: () {}, onIncrease: () {});
    expect(tester.takeException(), isNull);
  });
}
