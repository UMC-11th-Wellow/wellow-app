import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/wellow_progress_bar.dart';

void main() {
  Future<void> pump(WidgetTester tester, double value) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 320, child: WellowProgressBar(value: value)),
        ),
      ),
    ),
  );

  double filledWidth(WidgetTester tester) =>
      tester.getSize(find.byType(FractionallySizedBox)).width;

  testWidgets('값만큼 막대가 채워진다', (tester) async {
    await pump(tester, 0.5);
    expect(filledWidth(tester), 160);
  });

  testWidgets('0보다 작거나 1보다 큰 값은 잘라서 쓴다', (tester) async {
    await pump(tester, 1.5);
    expect(filledWidth(tester), 320);
    await pump(tester, -1);
    expect(filledWidth(tester), 0);
  });

  testWidgets('VoiceOver가 진행률을 읽는다', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, 0.25);
    expect(tester.getSemantics(find.byType(WellowProgressBar)), matchesSemantics(value: '25%'));
    handle.dispose();
  });
}
