import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/wellow_setting_row.dart';

void main() {
  Future<void> pump(WidgetTester tester, VoidCallback onTap) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: WellowSettingRow(title: '하루 목표', value: '10분', onTap: onTap),
      ),
    ),
  );

  testWidgets('누르면 onTap이 불린다', (tester) async {
    var tapped = 0;
    await pump(tester, () => tapped++);
    await tester.tap(find.text('하루 목표'));
    expect(tapped, 1);
  });

  testWidgets('지금 값은 오른쪽 끝 화살표 바로 옆에 붙는다', (tester) async {
    await pump(tester, () {});
    final rowRight = tester.getTopRight(find.byType(WellowSettingRow)).dx;
    final arrowLeft = tester.getTopLeft(find.text('  ›')).dx;
    expect(tester.getTopRight(find.text('10분')).dx, arrowLeft);
    expect(tester.getTopRight(find.text('  ›')).dx, rowRight - 16);
  });

  testWidgets('VoiceOver는 화살표 기호를 읽지 않는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, () {});
    expect(find.bySemanticsLabel(RegExp('›')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('하루 목표')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pump(tester, () {});
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  });

  testWidgets('값이 길면 줄을 바꿔서 글자 2배·320pt에서도 화면을 넘지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WellowSettingRow(title: '알림 시간', value: '매일 오전 9시부터 오후 10시까지', onTap: () {}),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getTopRight(find.text('  ›')).dx, 320 - 16);
    expect(tester.getTopLeft(find.text('알림 시간')).dx, 16);
  });
}
