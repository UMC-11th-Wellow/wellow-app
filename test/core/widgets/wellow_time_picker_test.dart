import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_time_picker.dart';

void main() {
  var current = const TimeOfDay(hour: 0, minute: 0);
  final changes = <TimeOfDay>[];
  // 테스트에서 부모처럼 값을 바꾼 뒤 다시 그릴 때 쓴다.
  StateSetter? rebuild;

  Future<void> pump(
    WidgetTester tester,
    TimeOfDay value, {
    TimeOfDay? earliest,
    TimeOfDay? latest,
  }) {
    current = value;
    changes.clear();
    return tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return WellowTimePicker(
                    value: current,
                    earliest: earliest,
                    latest: latest,
                    onChanged: (t) => setState(() {
                      current = t;
                      changes.add(t);
                    }),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 각 바퀴의 가로 가운데.
  Offset column(WidgetTester tester, int i, {double dy = 0}) {
    final rect = tester.getRect(find.byType(WellowTimePicker));
    return Offset(rect.left + rect.width / 6 * (i * 2 + 1), rect.center.dy + dy);
  }

  testWidgets('Figma처럼 높이 204에 고른 시각을 가운데 줄에 보여 준다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 22, minute: 0));
    expect(tester.getSize(find.byType(WellowTimePicker)).height, 204);
    final center = tester.getCenter(find.byType(WellowTimePicker)).dy;
    expect(tester.getCenter(find.text('오후')).dy, closeTo(center, 0.5));
    expect(tester.getCenter(find.text('10').first).dy, closeTo(center, 0.5));
    expect(tester.getCenter(find.text('00')).dy, closeTo(center, 0.5));
  });

  testWidgets('시 바퀴를 한 줄 위로 올리면 다음 시각이 된다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 22, minute: 0));
    // 손가락이 처음 움직이는 약 18은 끌기로 치지 않아서 한 줄(36)보다 조금 더 끈다.
    await tester.dragFrom(column(tester, 1), const Offset(0, -50));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 23, minute: 0));
  });

  testWidgets('아래 줄을 누르면 그 값으로 간다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 9, minute: 30));
    await tester.tapAt(column(tester, 2, dy: 48));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 9, minute: 40));
  });

  testWidgets('분과 시는 끝에서 처음으로 이어서 돈다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 23, minute: 50));
    await tester.tapAt(column(tester, 2, dy: 48));
    await tester.pumpAndSettle();
    expect(current.minute, 0);
    await tester.tapAt(column(tester, 1, dy: 48));
    await tester.pumpAndSettle();
    // 오후 11시 다음은 오후 12시(정오가 아니라 같은 오후 칸의 12). 오전·오후는 따로 고른다.
    expect(current, const TimeOfDay(hour: 12, minute: 0));
  });

  testWidgets('오전·오후는 돌지 않는다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 22, minute: 0));
    await tester.tapAt(column(tester, 0, dy: 48));
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
  });

  testWidgets('VoiceOver에서 칸마다 위아래로 쓸어 값을 바꾼다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const TimeOfDay(hour: 9, minute: 0));
    final minute = tester.getSemantics(find.bySemanticsLabel('분'));
    expect(minute.getSemanticsData().value, '00');
    tester.semantics.increase(find.semantics.byLabel('분'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 9, minute: 10));

    final period = tester.getSemantics(find.bySemanticsLabel('오전 오후'));
    expect(period.getSemanticsData().hasAction(SemanticsAction.decrease), isFalse);
    tester.semantics.increase(find.semantics.byLabel('오전 오후'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 21, minute: 10));
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, const TimeOfDay(hour: 22, minute: 0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('동작 줄이기를 켜면 미끄러지지 않고 바로 그 값에 멈춘다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester, const TimeOfDay(hour: 22, minute: 0));
    await tester.dragFrom(column(tester, 1), const Offset(0, -50));
    // 한 프레임만 그려도 이미 다음 시각이다(보통은 0.25초 동안 미끄러진다).
    await tester.pump();
    expect(current, const TimeOfDay(hour: 23, minute: 0));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('정오와 자정에서 분이나 오전·오후만 바꿔도 시는 그대로다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, const TimeOfDay(hour: 0, minute: 0));
    expect(find.text('12'), findsWidgets);
    tester.semantics.increase(find.semantics.byLabel('분'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 0, minute: 10));

    await pump(tester, const TimeOfDay(hour: 12, minute: 0));
    tester.semantics.increase(find.semantics.byLabel('분'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 12, minute: 10));

    await pump(tester, const TimeOfDay(hour: 12, minute: 0));
    tester.semantics.decrease(find.semantics.byLabel('오전 오후'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 0, minute: 0));
    handle.dispose();
  });

  testWidgets('분이 간격의 배수가 아니면 바로 알린다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 9, minute: 35));
    expect(tester.takeException(), isA<AssertionError>());
  });

  testWidgets('바퀴가 도는 중에 부모가 값을 바꾸면 그 값을 따른다', (tester) async {
    await pump(tester, const TimeOfDay(hour: 9, minute: 0));
    await tester.tapAt(column(tester, 1, dy: 48));
    await tester.pump(const Duration(milliseconds: 100));
    rebuild?.call(() => current = const TimeOfDay(hour: 11, minute: 0));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 11, minute: 0));
    expect(changes, isEmpty);
  });

  group('전화 시각 06:00~24:00처럼 범위를 주면', () {
    const earliest = TimeOfDay(hour: 6, minute: 0);
    const midnight = TimeOfDay(hour: 0, minute: 0);

    String? hourValue(WidgetTester tester) =>
        tester.getSemantics(find.bySemanticsLabel('시')).getSemanticsData().value;

    testWidgets('범위 밖 시각에서 멈추면 가장 가까운 범위 안 시각으로 돌아간다', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, const TimeOfDay(hour: 6, minute: 0), earliest: earliest, latest: midnight);
      tester.semantics.decrease(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 6, minute: 0));
      expect(hourValue(tester), '6');

      // 오후 1시에서 오전으로 바꾸면 새벽 1시가 되어 범위 밖이다. 더 가까운 자정으로 간다.
      await pump(
        tester,
        const TimeOfDay(hour: 13, minute: 0),
        earliest: earliest,
        latest: midnight,
      );
      tester.semantics.decrease(find.semantics.byLabel('오전 오후'));
      await tester.pumpAndSettle();
      expect(current, midnight);
      expect(hourValue(tester), '12');
      handle.dispose();
    });

    testWidgets('범위의 양 끝(오전 6:00, 오전 12:00)은 고를 수 있다', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        const TimeOfDay(hour: 23, minute: 50),
        earliest: earliest,
        latest: midnight,
      );
      tester.semantics.increase(find.semantics.byLabel('분'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 23, minute: 0));

      await pump(tester, const TimeOfDay(hour: 7, minute: 0), earliest: earliest, latest: midnight);
      tester.semantics.decrease(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, earliest);
      handle.dispose();
    });

    testWidgets('범위 밖 값을 받으면 바로 알린다', (tester) async {
      await pump(tester, const TimeOfDay(hour: 3, minute: 0), earliest: earliest, latest: midnight);
      expect(tester.takeException(), isA<AssertionError>());
    });
  });
}
