import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/widgets/wellow_pill.dart';

void main() {
  testWidgets('Figma처럼 옅은 주황 바탕에 주황 T8 글자, 높이 24다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: WellowPill(label: '플러스 구독 중')),
        ),
      ),
    );
    final text = tester.widget<Text>(find.text('플러스 구독 중'));
    expect(text.style?.color, WellowColors.primary);
    expect(text.style?.fontSize, WellowTextStyles.t8.fontSize);
    expect(text.style?.fontWeight, WellowTextStyles.t8.fontWeight);
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: find.byType(WellowPill), matching: find.byType(DecoratedBox)),
    );
    expect((box.decoration as BoxDecoration).color, WellowColors.primaryLow);
    expect(tester.getSize(find.byType(WellowPill)).height, 24);
  });
}
