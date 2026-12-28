import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';

void main() {
  const bodyKey = Key('body');

  // iOS는 키보드가 올라오면 padding의 홈 바 몫을 0으로 줄이고, viewPadding에는 그대로 남긴다.
  Future<void> pump(
    WidgetTester tester, {
    double homeBar = 34,
    double keyboard = 0,
    double? padding,
  }) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 700);
    tester.view.viewPadding = FakeViewPadding(bottom: homeBar);
    tester.view.padding = FakeViewPadding(bottom: padding ?? homeBar);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(tester.view.reset);

    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const ColoredBox(key: bodyKey, color: Color(0xFF000000), child: SizedBox.expand()),
          bottomNavigationBar: WellowBottomAction(
            child: WellowButton(label: '확인', onPressed: () {}),
          ),
        ),
      ),
    );
  }

  testWidgets('F1-08처럼 좌우 20, 버튼 위 16, 아래는 홈 바만큼 띄운다', (tester) async {
    await pump(tester);
    final button = tester.getRect(find.byType(WellowButton));
    final action = tester.getRect(find.byType(WellowBottomAction));
    expect(button.left, 20);
    expect(button.width, 360 - 20 * 2);
    expect(button.top - action.top, 16);
    expect(button.bottom, 700 - 34);
  });

  testWidgets('홈 바가 없는 기기에서는 아래도 16을 띄운다', (tester) async {
    await pump(tester, homeBar: 0);
    expect(tester.getRect(find.byType(WellowButton)).bottom, 700 - 16);
  });

  testWidgets('F1-04a처럼 키보드가 올라오면 버튼이 키보드 바로 위 16에 온다', (tester) async {
    await pump(tester, keyboard: 300, padding: 0);
    final button = tester.getRect(find.byType(WellowButton));
    expect(button.bottom, 700 - 300 - 16);
    // 본문은 버튼 위에서 끝나서 버튼에 가리지 않는다.
    expect(tester.getRect(find.byKey(bodyKey)).bottom, lessThanOrEqualTo(button.top));
  });

  testWidgets('키보드가 올라오기 시작할 때 버튼이 홈 바 여백보다 아래로 내려가지 않는다', (tester) async {
    // 키보드가 10만큼 올라온 순간. 키보드 위 16(=26)보다 홈 바 34가 크므로 34를 유지한다.
    await pump(tester, keyboard: 10, padding: 0);
    expect(tester.getRect(find.byType(WellowButton)).bottom, 700 - 34);

    // 키보드 + 16이 홈 바보다 커지면 그때부터 키보드를 따라 올라간다.
    await pump(tester, keyboard: 30, padding: 0);
    expect(tester.getRect(find.byType(WellowButton)).bottom, 700 - 30 - 16);
  });

  testWidgets('위쪽 그라데이션 16은 자리를 차지하지 않고 본문 위에 겹친다', (tester) async {
    await pump(tester);
    final action = tester.getRect(find.byType(WellowBottomAction));
    final fade = tester.getRect(
      find.descendant(
        of: find.byType(WellowBottomAction),
        matching: find.byKey(WellowBottomAction.fadeKey),
      ),
    );
    expect(fade.bottom, action.top);
    expect(fade.height, 16);
    expect(tester.getRect(find.byKey(bodyKey)).bottom, greaterThanOrEqualTo(fade.bottom));
  });
}
