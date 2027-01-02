import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/wellow_tab_bar.dart';
import 'package:wellow_app/core/design/wellow_theme.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

void main() {
  Future<List<WellowTab>> pump(WidgetTester tester, {double homeBar = 0}) async {
    final selected = <WellowTab>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: wellowTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(viewPadding: EdgeInsets.only(bottom: homeBar)),
            child: Scaffold(
              bottomNavigationBar: WellowTabBar(
                current: WellowTab.home,
                available: const [WellowTab.home, WellowTab.routine],
                onSelect: selected.add,
              ),
            ),
          ),
        ),
      ),
    );
    return selected;
  }

  testWidgets('네 탭이 Figma 순서대로 나오고 높이가 72다', (tester) async {
    await pump(tester);
    final xs = [
      for (final label in ['홈', '루틴', '기록', 'MY']) tester.getCenter(find.text(label)).dx,
    ];
    expect(xs, [...xs]..sort());
    expect(tester.getSize(find.byType(WellowTabBar)).height, 72);
  });

  testWidgets('누를 수 있는 탭만 알린다', (tester) async {
    final selected = await pump(tester);
    await tester.tap(find.text('루틴'));
    await tester.tap(find.text('기록'));
    await tester.tap(find.text('MY'));
    expect(selected, [WellowTab.routine]);
  });

  testWidgets('홈 바가 있으면 글자가 그 위에 놓인다', (tester) async {
    await pump(tester, homeBar: 34);
    final screenHeight = tester.getSize(find.byType(Scaffold)).height;
    expect(tester.getBottomLeft(find.text('홈')).dy, screenHeight - 34);
  });

  testWidgets('VoiceOver로 지금 탭과 누를 수 없는 탭을 안다', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('홈')),
      isSemantics(isButton: true, isSelected: true, isEnabled: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('루틴')),
      isSemantics(isButton: true, isSelected: false, isEnabled: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('기록')),
      isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
    );
    semantics.dispose();
  });

  testWidgets('탭 아이콘이 모두 앱에 들어 있다', (tester) async {
    for (final tab in WellowTab.values) {
      expect((await rootBundle.load(tab.iconPath)).lengthInBytes, greaterThan(0));
    }
  });

  for (final size in const [Size(320, 568), Size(840, 700)]) {
    testWidgets('글자를 2배로 키워도 ${size.width.toInt()}pt 화면에서 잘리지 않는다', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, homeBar: 34);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('MY')).width, lessThan(size.width / 4));
    });
  }
}
