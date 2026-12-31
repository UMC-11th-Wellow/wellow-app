import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/widgets/welly_character.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('포즈마다 이미지가 앱에 들어 있다', () async {
    for (final pose in WellyPose.values) {
      expect(pose.assetPath, endsWith('.webp'), reason: pose.name);
      // pubspec.yaml에 등록하지 않았으면 여기서 실패한다.
      final data = await rootBundle.load(pose.assetPath);
      expect(data.lengthInBytes, greaterThan(0), reason: pose.name);
    }
  });

  testWidgets('너비를 주면 Figma처럼 정사각 크기가 된다', (tester) async {
    await tester.pumpWidget(const Center(child: WellyCharacter(pose: WellyPose.front, width: 150)));

    expect(tester.getSize(find.byType(WellyCharacter)), const Size(150, 150));
  });

  testWidgets('부모가 너비를 줄여도 정사각 비율을 지킨다', (tester) async {
    await tester.pumpWidget(
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: const WellyCharacter(pose: WellyPose.front, width: 166),
        ),
      ),
    );

    expect(tester.getSize(find.byType(WellyCharacter)), const Size(120, 120));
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
    // 테스트 환경에서는 그림을 VoiceOver에서 빼지 않아도 위 검사가 통과한다.
    // 그래서 그림이 VoiceOver에서 빠지도록 그려지는지도 직접 확인한다.
    expect(tester.widget<Image>(find.byType(Image)).excludeFromSemantics, isTrue);
    semantics.dispose();
  });
}
