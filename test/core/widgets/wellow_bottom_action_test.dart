import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/wellow_bottom_action.dart';
import 'package:wellow_app/core/widgets/wellow_button.dart';

void main() {
  testWidgets('홈 바 여백만큼 버튼을 위로 올린다', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 700);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: WellowBottomAction(
            child: WellowButton(label: '확인', onPressed: () {}),
          ),
        ),
      ),
    );

    // 화면 아래 700에서 홈 바 34와 안쪽 여백 16을 뺀 자리.
    expect(tester.getBottomLeft(find.byType(WellowButton)).dy, 700 - 34 - 16);
    expect(tester.getSize(find.byType(WellowButton)).width, 360 - 16 * 2);
  });
}
