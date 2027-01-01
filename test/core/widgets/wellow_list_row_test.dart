import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/widgets/wellow_list_row.dart';

void main() {
  Future<void> pump(WidgetTester tester, {String value = '조이', VoidCallback? onTap}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WellowListRow(title: '부르는 이름', value: value, onTap: onTap),
          ),
        ),
      );

  testWidgets('누르면 onTap이 불린다', (tester) async {
    var tapped = 0;
    await pump(tester, onTap: () => tapped++);
    await tester.tap(find.text('부르는 이름'));
    expect(tapped, 1);
  });

  testWidgets('누르는 영역은 높이 44 이상이다', (tester) async {
    await pump(tester, onTap: () {});
    expect(tester.getSize(find.byType(WellowListRow)).height, greaterThanOrEqualTo(44));
  });

  testWidgets('제목은 검은 글자, 지금 값과 화살표는 회색 글자다', (tester) async {
    await pump(tester, onTap: () {});
    expect(tester.widget<Text>(find.text('부르는 이름')).style?.color, WellowColors.onSurface);
    expect(
      tester.widget<Text>(find.text('조이')).style?.color,
      WellowColors.onSurfaceContainerHighest,
    );
    expect(
      tester.widget<Text>(find.text('›')).style?.color,
      WellowColors.onSurfaceContainerHighest,
    );
  });

  testWidgets('값이 없으면 화살표만 오른쪽 끝에 보인다', (tester) async {
    await pump(tester, value: '', onTap: () {});
    expect(find.text('›'), findsOneWidget);
    expect(
      tester.getTopRight(find.text('›')).dx,
      tester.getTopRight(find.byType(WellowListRow)).dx,
    );
  });

  testWidgets('VoiceOver는 제목과 값을 버튼으로 읽고 화살표는 읽지 않는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, onTap: () {});
    expect(find.bySemanticsLabel(RegExp('›')), findsNothing);
    expect(
      tester.getSemantics(find.byType(WellowListRow)),
      matchesSemantics(
        label: '부르는 이름\n조이',
        isButton: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('onTap이 없으면 버튼으로 읽지 않는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(
      tester.getSemantics(find.byType(WellowListRow)),
      isSemantics(isButton: false, hasTapAction: false),
    );
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, value: '오후 10:00 아주 긴 값', onTap: () {});
    expect(tester.takeException(), isNull);
  });
}
