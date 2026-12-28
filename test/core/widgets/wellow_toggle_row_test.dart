import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/wellow_toggle_row.dart';

void main() {
  Future<void> pump(WidgetTester tester, {required bool value, ValueChanged<bool>? onChanged}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WellowToggleRow(
              title: '전체 알림',
              subtitle: '끄면 모든 알림이 멈춰요',
              value: value,
              onChanged: onChanged,
            ),
          ),
        ),
      );

  testWidgets('줄을 누르면 반대 값으로 바꾸라고 알린다', (tester) async {
    bool? changed;
    await pump(tester, value: true, onChanged: (value) => changed = value);
    await tester.tap(find.text('전체 알림'));
    expect(changed, isFalse);
  });

  testWidgets('VoiceOver가 켜짐 여부를 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, value: true, onChanged: (_) {});
    expect(
      tester.getSemantics(find.byType(WellowToggleRow)),
      matchesSemantics(
        label: '전체 알림\n끄면 모든 알림이 멈춰요',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('글자를 2배로 키워도 320pt 화면에서 잘리지 않는다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 700);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pump(tester, value: false, onChanged: (_) {});
    expect(tester.takeException(), isNull);
  });

  testWidgets('못 쓰는 상태면 Figma F7-04a처럼 줄 전체가 45%로 흐려진다', (tester) async {
    await pump(tester, value: false);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: find.text('전체 알림'), matching: find.byType(Opacity)),
    );
    expect(opacity.opacity, 0.45);

    await pump(tester, value: false, onChanged: (_) {});
    expect(find.ancestor(of: find.text('전체 알림'), matching: find.byType(Opacity)), findsNothing);
  });
}
