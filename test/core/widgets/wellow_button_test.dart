import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('누르면 onPressed가 불린다', (tester) async {
    var pressed = 0;
    await pump(tester, WellowButton(label: '다음', onPressed: () => pressed++));
    await tester.tap(find.text('다음'));
    expect(pressed, 1);
  });

  testWidgets('onPressed가 없으면 회색 비활성 모양이 된다', (tester) async {
    await pump(tester, const WellowButton(label: '다음', onPressed: null));
    final material = tester.widget<Material>(
      find.descendant(of: find.byType(WellowButton), matching: find.byType(Material)),
    );
    final text = tester.widget<Text>(find.text('다음'));
    expect(material.color, WellowColors.bgDisabled);
    expect(text.style?.color, WellowColors.fgDisabled);
  });

  testWidgets('Figma처럼 높이가 52다', (tester) async {
    await pump(tester, WellowButton(label: '다음', onPressed: () {}));
    expect(tester.getSize(find.byType(WellowButton)).height, WellowButton.minHeight);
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
        Padding(
          padding: const EdgeInsets.all(16),
          child: WellowButton(
            label: '오늘의 루틴 보기',
            variant: WellowButtonVariant.secondary,
            onPressed: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    });
  }

  testWidgets('Muted 버튼은 못 누를 때도 Figma F1-08처럼 회색 바탕에 흰 글자다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      const WellowButton(label: '다음', onPressed: null, variant: WellowButtonVariant.muted),
    );
    final material = tester.widget<Material>(
      find.descendant(of: find.byType(WellowButton), matching: find.byType(Material)),
    );
    expect(material.color, WellowColors.onSurfaceLowest);
    expect(tester.widget<Text>(find.text('다음')).style?.color, WellowColors.onPrimary);
    expect(
      tester.getSemantics(find.byType(WellowButton)).flagsCollection.isEnabled,
      Tristate.isFalse,
    );
    handle.dispose();
  });
}
