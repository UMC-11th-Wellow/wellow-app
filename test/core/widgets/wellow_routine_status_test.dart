import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';
import 'package:wellow_app/core/widgets/wellow_routine_status.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    WellowRoutineState? value,
    ValueChanged<WellowRoutineState>? onChanged,
  }) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 320,
            child: WellowRoutineStatus(value: value, onChanged: onChanged),
          ),
        ),
      ),
    ),
  );

  testWidgets('칸을 누르면 그 상태로 onChanged가 불린다', (tester) async {
    WellowRoutineState? picked;
    await pump(tester, value: WellowRoutineState.done, onChanged: (s) => picked = s);
    await tester.tap(find.text('못 함'));
    expect(picked, WellowRoutineState.missed);
  });

  testWidgets('고른 칸만 검은 바탕에 흰 글자다', (tester) async {
    await pump(tester, value: WellowRoutineState.partial);
    expect(tester.widget<Text>(find.text('부분 완료')).style?.color, WellowColors.surface);
    expect(
      tester.widget<Text>(find.text('완료')).style?.color,
      WellowColors.onSurfaceContainerHighest,
    );
    expect(tester.getSize(find.byType(WellowRoutineStatus)).height, 48);
  });

  testWidgets('VoiceOver는 고른 칸을 "선택됨"으로 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, value: WellowRoutineState.planned, onChanged: (_) {});
    final data = tester.getSemantics(find.text('할 예정')).getSemanticsData();
    expect(data.label, '할 예정');
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, value: WellowRoutineState.done, onChanged: (_) {});
    expect(tester.takeException(), isNull);
  });

  testWidgets('칸 위아래 여백까지 눌러져서 누르는 영역이 44 이상이다', (tester) async {
    WellowRoutineState? picked;
    await pump(tester, onChanged: (s) => picked = s);
    final box = tester.getRect(find.byType(WellowRoutineStatus));
    final done = tester.getCenter(find.text('완료'));
    // 칸(40) 바깥, 컴포넌트 맨 위 여백을 누른다.
    await tester.tapAt(Offset(done.dx, box.top + 1));
    expect(picked, WellowRoutineState.done);
    picked = null;
    await tester.tapAt(Offset(done.dx, box.bottom - 1));
    expect(picked, WellowRoutineState.done);
  });
}
