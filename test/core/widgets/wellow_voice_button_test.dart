import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_voice_button.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required bool playing, VoidCallback? onPressed}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: WellowVoiceButton(isPlaying: playing, onPressed: onPressed),
            ),
          ),
        ),
      );

  test('재생 아이콘이 앱에 들어 있다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final data = await rootBundle.load(WellowVoiceButton.playAsset);
    expect(data.lengthInBytes, greaterThan(0));
  });

  testWidgets('멈춰 있으면 "목소리 듣기", 나오는 중이면 "목소리 멈추기"로 읽는다', (tester) async {
    await pump(tester, playing: false, onPressed: () {});
    expect(find.bySemanticsLabel('목소리 듣기'), findsOneWidget);
    await pump(tester, playing: true, onPressed: () {});
    expect(find.bySemanticsLabel('목소리 멈추기'), findsOneWidget);
  });

  testWidgets('누르거나 VoiceOver로 두 번 탭하면 onPressed가 불린다', (tester) async {
    final handle = tester.ensureSemantics();
    var pressed = 0;
    await pump(tester, playing: false, onPressed: () => pressed++);
    await tester.tap(find.byType(WellowVoiceButton));
    tester.semantics.tap(find.semantics.byLabel('목소리 듣기'));
    expect(pressed, 2);
    handle.dispose();
  });

  testWidgets('Figma처럼 132×44 글자 버튼이고 멈춰 있으면 "▶ 목소리 듣기"를 보여 준다', (tester) async {
    await pump(tester, playing: false, onPressed: () {});
    expect(tester.getSize(find.byType(WellowVoiceButton)), const Size(132, 44));
    final text = tester.widget<Text>(find.text('목소리 듣기'));
    expect(text.style?.color, WellowColors.primary);
    expect(text.style?.fontSize, 14);
    expect(text.style?.fontWeight, FontWeight.w600);
    expect(find.byType(SvgPicture), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('나오는 중이면 "‖ 멈추기"를 보여 주고 막대는 주황 3×12다', (tester) async {
    await pump(tester, playing: true, onPressed: () {});
    expect(tester.getSize(find.byType(WellowVoiceButton)), const Size(132, 44));
    expect(find.text('멈추기'), findsOneWidget);
    final bars = find.descendant(
      of: find.byType(WellowVoiceButton),
      matching: find.byType(DecoratedBox),
    );
    expect(bars, findsNWidgets(2));
    for (final bar in tester.widgetList<DecoratedBox>(bars)) {
      expect((bar.decoration as BoxDecoration).color, WellowColors.primary);
    }
    expect(tester.getSize(bars.first), const Size(3, 12));
  });

  testWidgets('320pt 화면에서 글자를 2배로 키워도 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, playing: false, onPressed: () {});
    expect(tester.takeException(), isNull);
  });
}
