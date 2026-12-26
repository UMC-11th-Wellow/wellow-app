import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('포즈마다 이미지가 앱에 들어 있다', () async {
    for (final pose in WellyPose.values) {
      // pubspec.yaml에 등록하지 않았으면 여기서 실패한다.
      final data = await rootBundle.load(pose.assetPath);
      expect(data.lengthInBytes, greaterThan(0), reason: pose.name);
    }
  });

  testWidgets('너비를 주면 Figma처럼 10:11 크기가 된다', (tester) async {
    await tester.pumpWidget(const Center(child: WellyCharacter(pose: WellyPose.front, width: 150)));

    expect(tester.getSize(find.byType(WellyCharacter)), const Size(150, 165));
  });

  testWidgets('꾸밈 그림이라 VoiceOver가 읽지 않는다', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: WellyCharacter(pose: WellyPose.greet, width: 120)),
      ),
    );

    expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
    semantics.dispose();
  });
}
