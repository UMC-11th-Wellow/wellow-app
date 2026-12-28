import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_sheet_header.dart';

void main() {
  Future<void> pump(WidgetTester tester, {String title = '시간', VoidCallback? onClose}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 360,
                child: WellowSheetHeader(title: title, onClose: onClose ?? () {}),
              ),
            ),
          ),
        ),
      );

  test('닫기 아이콘이 앱에 들어 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = await rootBundle.load(WellowSheetHeader.iconAsset);
    expect(data.lengthInBytes, greaterThan(0));
  });

  testWidgets('닫기를 누르면 onClose가 불린다', (tester) async {
    var closed = 0;
    await pump(tester, onClose: () => closed++);
    await tester.tap(find.bySemanticsLabel('닫기'));
    expect(closed, 1);
  });

  testWidgets('VoiceOver로 두 번 탭해도 onClose가 불린다', (tester) async {
    final handle = tester.ensureSemantics();
    var closed = 0;
    await pump(tester, onClose: () => closed++);
    final node = tester.getSemantics(find.bySemanticsLabel('닫기'));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(closed, 1);
    handle.dispose();
  });

  testWidgets('Figma처럼 높이 68에 제목은 가운데, 닫기 아이콘은 오른쪽 16에 온다', (tester) async {
    await pump(tester);
    final header = find.byType(WellowSheetHeader);
    expect(tester.getSize(header).height, 12 + 56);
    expect(tester.getCenter(find.text('시간')).dx, tester.getCenter(header).dx);
    final close = find.byType(InkResponse);
    expect(tester.getTopRight(header).dx - (tester.getCenter(close).dx + 12), 16);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('제목이 길어도 닫기 버튼과 겹치지 않는다', (tester) async {
    await pump(tester, title: '아주 긴 시트 제목이 들어가면 말줄임표로 줄어들어요');
    final titleRight = tester.getTopRight(find.byType(Text)).dx;
    final closeLeft = tester.getTopLeft(find.byType(InkResponse)).dx;
    expect(titleRight, lessThanOrEqualTo(closeLeft));
    expect(tester.takeException(), isNull);
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pump(tester, title: '하루목표');
    expect(tester.takeException(), isNull);
  });

  testWidgets('320pt·글자 2배에서 제목이 두 줄까지 들어가 말줄임 없이 보인다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pump(tester, title: '알림 시간 고르기');
    final paragraph = tester.renderObject<RenderParagraph>(find.text('알림 시간 고르기'));
    expect(paragraph.didExceedMaxLines, isFalse);
    expect(tester.takeException(), isNull);
  });
}
