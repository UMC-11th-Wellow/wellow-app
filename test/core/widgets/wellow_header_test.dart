import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_header.dart';

void main() {
  Future<void> pump(WidgetTester tester, VoidCallback onBack) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(appBar: WellowHeader(onBack: onBack)),
    ),
  );

  test('뒤로 가기 아이콘이 앱에 들어 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = await rootBundle.load(WellowHeader.iconAsset);
    expect(data.lengthInBytes, greaterThan(0));
  });

  testWidgets('아이콘을 누르면 onBack이 불린다', (tester) async {
    var backed = 0;
    await pump(tester, () => backed++);
    await tester.tap(find.bySemanticsLabel('뒤로 가기'));
    expect(backed, 1);
  });

  testWidgets('VoiceOver로 두 번 탭해도 onBack이 불린다', (tester) async {
    final handle = tester.ensureSemantics();
    var backed = 0;
    await pump(tester, () => backed++);
    final node = tester.getSemantics(find.bySemanticsLabel('뒤로 가기'));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(backed, 1);
    handle.dispose();
  });

  testWidgets('Figma처럼 아이콘이 왼쪽 16에 오고 누르는 영역은 44 이상이다', (tester) async {
    await pump(tester, () {});
    final icon = find.byType(InkResponse);
    expect(tester.getCenter(icon).dx - 12, 16);
    expect(tester.getSize(icon).width, greaterThanOrEqualTo(44));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('상태 표시줄 아래에 높이 56으로 붙는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 44);
    addTearDown(tester.view.reset);
    await pump(tester, () {});
    expect(tester.getTopLeft(find.byType(InkResponse)).dy, 44 + (56 - 48) / 2);
  });

  testWidgets('오른쪽 글자 버튼은 오른쪽 16에 오고 누르는 영역은 44 이상이다', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          appBar: WellowHeader(
            onBack: () {},
            action: WellowHeaderAction(label: '건너뛰기', onTap: () => tapped++),
          ),
        ),
      ),
    );
    final text = find.text('건너뛰기');
    expect(tester.getTopRight(text).dx, tester.getTopRight(find.byType(WellowHeader)).dx - 16);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await tester.tap(text);
    expect(tapped, 1);
  });
}
