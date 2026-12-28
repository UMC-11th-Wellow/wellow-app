import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/widgets/wellow_choice.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

  Color? background(WidgetTester tester) => tester
      .widget<Material>(
        find.descendant(of: find.byType(WellowChoice), matching: find.byType(Material)),
      )
      .color;

  testWidgets('누르면 onTap이 불린다', (tester) async {
    var tapped = 0;
    await pump(
      tester,
      WellowChoice(
        title: '매일',
        subtitle: '월요일부터 일요일까지',
        type: WellowChoiceType.radio,
        onTap: () => tapped++,
      ),
    );
    await tester.tap(find.text('매일'));
    expect(tapped, 1);
  });

  testWidgets('하나만 고르는 줄은 고르면 바탕이 옅은 주황이 된다', (tester) async {
    await pump(
      tester,
      WellowChoice(
        title: '평일',
        subtitle: '월요일부터 금요일까지',
        type: WellowChoiceType.radio,
        isSelected: true,
        onTap: () {},
      ),
    );
    expect(background(tester), WellowColors.primaryLow);
  });

  testWidgets('여러 개 고르는 줄은 골라도 바탕이 그대로다', (tester) async {
    await pump(
      tester,
      WellowChoice(
        title: '학교 시간표',
        subtitle: '캘린더',
        type: WellowChoiceType.checkbox,
        isSelected: true,
        onTap: () {},
      ),
    );
    expect(background(tester), WellowColors.surfaceLowest);
    expect(find.text('✓'), findsOneWidget);
  });

  testWidgets('VoiceOver가 선택 여부를 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      WellowChoice(
        title: '평일',
        subtitle: '월요일부터 금요일까지',
        type: WellowChoiceType.radio,
        isSelected: true,
        onTap: () {},
      ),
    );
    expect(
      tester.getSemantics(find.byType(WellowChoice)),
      matchesSemantics(
        label: '평일\n월요일부터 금요일까지',
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  for (final width in const [320.0, 840.0]) {
    testWidgets('${width.toInt()}pt 화면에서 글자를 2배로 키워도 잘리지 않는다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 700);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pump(
        tester,
        WellowChoice(
          title: '직접 입력하기',
          subtitle: '시작 전 행동 입력 · 최대 10자',
          type: WellowChoiceType.link,
          onTap: () {},
        ),
      );

      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    });
  }
}
