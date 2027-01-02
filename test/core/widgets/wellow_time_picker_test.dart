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
    // 오후 11시 다음은 자정(오전 12시)이다. 11과 12 사이를 넘으면 오전·오후도 바뀐다.
    expect(current, const TimeOfDay(hour: 0, minute: 0));
  });

  testWidgets('시가 11과 12 사이를 넘으면 오전·오후도 함께 바뀐다', (tester) async {
    final handle = tester.ensureSemantics();
    // 오전 11시 → 오후 12시(정오)
    await pump(tester, const TimeOfDay(hour: 11, minute: 30));
    tester.semantics.increase(find.semantics.byLabel('시'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 12, minute: 30));
    expect(tester.getSemantics(find.bySemanticsLabel('오전 오후')).getSemanticsData().value, '오후');

    // 오후 12시(정오) → 오전 11시
    tester.semantics.decrease(find.semantics.byLabel('시'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 11, minute: 30));

    // 오전 12시(자정) → 오후 11시
    await pump(tester, const TimeOfDay(hour: 0, minute: 0));
    tester.semantics.decrease(find.semantics.byLabel('시'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 23, minute: 0));

    // 12와 1 사이는 오전·오후가 그대로다.
    await pump(tester, const TimeOfDay(hour: 12, minute: 0));
    tester.semantics.increase(find.semantics.byLabel('시'));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 13, minute: 0));
    handle.dispose();
  });

  testWidgets('시 바퀴를 한 바퀴(12칸) 돌리면 오전·오후가 바뀐다', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester, const TimeOfDay(hour: 9, minute: 0));
    // 끌기로 치지 않는 약 18을 더해 12줄(432)만큼 끈다.
    await tester.dragFrom(column(tester, 1), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(current, const TimeOfDay(hour: 21, minute: 0));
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

    SemanticsData wheel(WidgetTester tester, String label) =>
        tester.getSemantics(find.bySemanticsLabel(label)).getSemanticsData();

    Future<void> pumpCall(WidgetTester tester, TimeOfDay value) =>
        pump(tester, value, earliest: earliest, latest: midnight);

    testWidgets('오전에는 시 바퀴에 12(자정)와 6~11만 나온다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCall(tester, const TimeOfDay(hour: 6, minute: 0));
      expect(wheel(tester, '시').value, '6');
      // 바로 위 칸이 5가 아니라 12(자정)다.
      expect(find.text('5'), findsNothing);
      expect(find.text('4'), findsNothing);
      expect(find.text('12'), findsOneWidget);

      tester.semantics.decrease(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, midnight);
      expect(wheel(tester, '시').value, '12');
      // 올리면 6시다.
      tester.semantics.increase(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, earliest);
      handle.dispose();
    });

    testWidgets('오후 11시에서 시 바퀴를 한 칸 올리면 자정이 된다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCall(tester, const TimeOfDay(hour: 23, minute: 0));
      await tester.dragFrom(column(tester, 1), const Offset(0, -50));
      await tester.pumpAndSettle();
      expect(current, midnight);
      expect(wheel(tester, '오전 오후').value, '오전');
      expect(wheel(tester, '시').value, '12');

      // 자정에서 한 칸 내리면 다시 오후 11시다.
      tester.semantics.decrease(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 23, minute: 0));

      // 오후 11:30 다음 자정은 분이 00뿐이라 12:00이 된다.
      await pumpCall(tester, const TimeOfDay(hour: 23, minute: 30));
      tester.semantics.increase(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, midnight);

      // 오전 11시 다음은 오후 12시(정오)다.
      await pumpCall(tester, const TimeOfDay(hour: 11, minute: 0));
      tester.semantics.increase(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 12, minute: 0));
      handle.dispose();
    });

    testWidgets('한 번에 여러 칸 돌려도 11과 12 사이를 넘으면 12에서 멈춘다', (tester) async {
      // 오전 시 바퀴는 12, 6~11이라 12 다음 칸이 6이다. 그대로 두면 오전 11시에서 두 칸 올려
      // 손을 뗄 때 오전·오후만 바뀌어 오후 6시가 된다.
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final handle = tester.ensureSemantics();
      // 손가락이 처음 움직이는 약 18은 끌기로 치지 않는다.
      Future<void> dragRows(int rows) async {
        await tester.dragFrom(column(tester, 1), Offset(0, -(18 + 36.0 * rows.abs()) * rows.sign));
        await tester.pumpAndSettle();
      }

      // 오전 11시에서 2칸, 오전 10시에서 3칸 → 정오
      await pumpCall(tester, const TimeOfDay(hour: 11, minute: 0));
      await dragRows(2);
      expect(current, const TimeOfDay(hour: 12, minute: 0));
      await pumpCall(tester, const TimeOfDay(hour: 10, minute: 0));
      await dragRows(3);
      expect(current, const TimeOfDay(hour: 12, minute: 0));

      // 오후 11시에서 2칸 → 자정. 바퀴도 12를 보여 준다.
      await pumpCall(tester, const TimeOfDay(hour: 23, minute: 0));
      await dragRows(2);
      expect(current, midnight);
      expect(wheel(tester, '시').value, '12');

      // 반대로 자정에서 2칸 내리면 오후 11시, 정오에서 2칸 내리면 오전 11시
      await pumpCall(tester, midnight);
      await dragRows(-2);
      expect(current, const TimeOfDay(hour: 23, minute: 0));
      await pumpCall(tester, const TimeOfDay(hour: 12, minute: 0));
      await dragRows(-2);
      expect(current, const TimeOfDay(hour: 11, minute: 0));
      handle.dispose();
    });

    testWidgets('오후 1시에서 시 바퀴를 한 칸 내리면 오전·오후는 그대로 오후 12시(정오)다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCall(tester, const TimeOfDay(hour: 13, minute: 30));
      // 손가락으로 한 줄 내린다.
      await tester.dragFrom(column(tester, 1), const Offset(0, 50));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 12, minute: 30));
      expect(wheel(tester, '오전 오후').value, '오후');
      expect(wheel(tester, '시').value, '12');

      // 다시 한 칸 올리면 오후 1시다.
      tester.semantics.increase(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 13, minute: 30));
      handle.dispose();
    });

    testWidgets('자정(오전 12시)이면 분 바퀴에 00만 나온다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCall(tester, midnight);
      expect(wheel(tester, '분').value, '00');
      expect(wheel(tester, '분').hasAction(SemanticsAction.increase), isFalse);
      expect(wheel(tester, '분').hasAction(SemanticsAction.decrease), isFalse);
      // 시 바퀴는 위로 11, 10이 보이므로 시 바퀴에 없는 분 값으로 확인한다.
      expect(find.text('20'), findsNothing);
      expect(find.text('50'), findsNothing);

      // 오전 6:30에서 12시로 내리면 12:30은 고를 수 없으니 12:00이 된다.
      await pumpCall(tester, const TimeOfDay(hour: 6, minute: 30));
      tester.semantics.decrease(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, midnight);
      handle.dispose();
    });

    testWidgets('오전·오후를 바꿔 고를 수 없는 시각이 되면 가장 가까운 시각으로 옮긴다', (tester) async {
      final handle = tester.ensureSemantics();
      // 오후 1시 → 오전 1시는 없다. 더 가까운 자정으로 간다.
      await pumpCall(tester, const TimeOfDay(hour: 13, minute: 0));
      tester.semantics.decrease(find.semantics.byLabel('오전 오후'));
      await tester.pumpAndSettle();
      expect(current, midnight);
      expect(wheel(tester, '시').value, '12');

      // 오후 11:50 → 오전 11:50은 고를 수 있어 그대로다.
      await pumpCall(tester, const TimeOfDay(hour: 23, minute: 50));
      tester.semantics.decrease(find.semantics.byLabel('오전 오후'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 11, minute: 50));

      // 자정 → 오후 12:00(정오)
      await pumpCall(tester, midnight);
      tester.semantics.increase(find.semantics.byLabel('오전 오후'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 12, minute: 0));
      handle.dispose();
    });

    testWidgets('오후에는 12~11시를 모두 고르고, 정오에서 내리면 오전 11시다', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpCall(tester, const TimeOfDay(hour: 23, minute: 50));
      tester.semantics.increase(find.semantics.byLabel('분'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 23, minute: 0));

      await pumpCall(tester, const TimeOfDay(hour: 12, minute: 0));
      tester.semantics.decrease(find.semantics.byLabel('시'));
      await tester.pumpAndSettle();
      expect(current, const TimeOfDay(hour: 11, minute: 0));
      handle.dispose();
    });

    testWidgets('범위 밖 값을 받으면 바로 알린다', (tester) async {
      await pump(tester, const TimeOfDay(hour: 3, minute: 0), earliest: earliest, latest: midnight);
      expect(tester.takeException(), isA<AssertionError>());
    });
  });
}
