import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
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
    final node = tester.getSemantics(find.bySemanticsLabel('목소리 듣기'));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    expect(pressed, 2);
    handle.dispose();
  });

  testWidgets('Figma처럼 44 원이고 정지 막대는 진한 주황이다', (tester) async {
    await pump(tester, playing: true, onPressed: () {});
    expect(tester.getSize(find.byType(WellowVoiceButton)), const Size(44, 44));
    final bars = tester.widgetList<DecoratedBox>(
      find.descendant(of: find.byType(WellowVoiceButton), matching: find.byType(DecoratedBox)),
    );
    expect(
      bars.map((b) => (b.decoration as BoxDecoration).color),
      everyElement(WellowColors.primaryHigh),
    );
    expect(bars, hasLength(2));
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });
}
