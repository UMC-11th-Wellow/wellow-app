import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/widgets/wellow_divider.dart';

void main() {
  testWidgets('묶음 사이 선은 4, 줄 사이 선은 1 두께로 너비를 채운다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: Column(
              children: [
                WellowDivider.section(key: Key('section')),
                WellowDivider.boundary(key: Key('boundary')),
                WellowDivider.list(key: Key('list')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const Key('section'))), const Size(360, 4));
    expect(tester.getSize(find.byKey(const Key('boundary'))), const Size(360, 1));
    expect(tester.getSize(find.byKey(const Key('list'))), const Size(360, 1));
  });

  testWidgets('목록 선은 Figma Divider / List & Inset처럼 surfaceLow 색이다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: WellowDivider.list())));
    final box = tester.widget<ColoredBox>(
      find.descendant(of: find.byType(WellowDivider), matching: find.byType(ColoredBox)),
    );
    expect(box.color, WellowColors.surfaceLow);
  });

  testWidgets('묶음 사이 선은 Figma Divider / Section처럼 surfaceLowest 색이다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: WellowDivider.section())));
    final box = tester.widget<ColoredBox>(
      find.descendant(of: find.byType(WellowDivider), matching: find.byType(ColoredBox)),
    );
    expect(box.color, WellowColors.surfaceLowest);
  });
}
