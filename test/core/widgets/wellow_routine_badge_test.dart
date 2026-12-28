import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_routine_badge.dart';

void main() {
  Future<void> pump(WidgetTester tester, WellowRoutineBadgeStatus status) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(child: WellowRoutineBadge(status: status)),
      ),
    ),
  );

  Color? background(WidgetTester tester) =>
      (tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(WellowRoutineBadge),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration)
          .color;

  testWidgets('완료는 주황, 부분 완료는 노랑, 확인 안 됨은 회색이다', (tester) async {
    await pump(tester, WellowRoutineBadgeStatus.done);
    expect(background(tester), WellowColors.badgeDoneBg);
    expect(tester.widget<Text>(find.text('완료')).style?.color, WellowColors.badgeDoneFg);

    await pump(tester, WellowRoutineBadgeStatus.partial);
    expect(background(tester), WellowColors.badgePartialBg);
    expect(find.text('부분 완료'), findsOneWidget);

    await pump(tester, WellowRoutineBadgeStatus.unconfirmed);
    expect(background(tester), WellowColors.badgeUnconfirmedBg);
    expect(find.text('확인 안 됨 ›'), findsOneWidget);
  });

  testWidgets('VoiceOver는 화살표 없이 상태만 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, WellowRoutineBadgeStatus.unconfirmed);
    expect(find.bySemanticsLabel('확인 안 됨'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('›')), findsNothing);
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, WellowRoutineBadgeStatus.unconfirmed);
    expect(tester.takeException(), isNull);
  });

  testWidgets('누를 수 있게 하면 손가락과 VoiceOver 모두 누를 수 있다', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: WellowRoutineBadge(
              status: WellowRoutineBadgeStatus.unconfirmed,
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(WellowRoutineBadge));
    expect(taps, 1);
    final node = tester.getSemantics(find.bySemanticsLabel('확인 안 됨'));
    expect(node.flagsCollection.isButton, isTrue);
    tester.semantics.tap(find.semantics.byLabel('확인 안 됨'));
    expect(taps, 2);
    handle.dispose();
  });

  testWidgets('누를 수 있으면 겉모양은 그대로 두고 누르는 영역만 44×44 이상이다', (tester) async {
    var taps = 0;
    Future<void> pumpBadge({VoidCallback? onTap}) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: WellowRoutineBadge(status: WellowRoutineBadgeStatus.done, onTap: onTap),
          ),
        ),
      ),
    );
    Rect visible() => tester.getRect(
      find.descendant(of: find.byType(WellowRoutineBadge), matching: find.byType(DecoratedBox)),
    );

    await pumpBadge(onTap: () => taps++);
    final area = tester.getRect(find.byType(WellowRoutineBadge));
    expect(area.height, greaterThanOrEqualTo(44));
    expect(area.width, greaterThanOrEqualTo(44));
    expect(visible().height, 28);
    // 보이는 배지 바깥, 누르는 영역 맨 위를 눌러도 불린다.
    await tester.tapAt(Offset(area.center.dx, area.top + 1));
    expect(taps, 1);

    // 누를 수 없으면 자리를 더 차지하지 않는다.
    await pumpBadge();
    expect(tester.getSize(find.byType(WellowRoutineBadge)).height, 28);
  });
}
