import 'package:material_ui/material_ui.dart';

/// 웰리 포즈 9종. 이미지는 Figma `07 웰리 캐릭터 · 포즈 에셋`의 `Welly · 스탠딩 포즈 9종` 원본을
/// 750×750 WebP(품질 90)로 줄인 것이다. 그림 자체는 고치지 않는다.
enum WellyPose {
  front('assets/images/img_welly_front.webp'),
  greet('assets/images/img_welly_greet.webp'),
  cheer('assets/images/img_welly_cheer.webp'),
  meditate('assets/images/img_welly_meditate.webp'),
  sleep('assets/images/img_welly_sleep.webp'),
  tilt('assets/images/img_welly_tilt.webp'),
  listen('assets/images/img_welly_listen.webp'),
  read('assets/images/img_welly_read.webp'),
  stretch('assets/images/img_welly_stretch.webp');

  const WellyPose(this.assetPath);

  final String assetPath;
}

/// 웰리 캐릭터. Figma 컴포넌트(`Welly / Standing / 01 정면 기본` 등)처럼 정사각 틀 안에 원본을 맞춰 넣는다.
/// 꾸밈 그림이라 VoiceOver는 읽지 않는다. 뜻이 있는 글은 옆의 문구로 전한다.
class WellyCharacter extends StatelessWidget {
  const WellyCharacter({required this.pose, required this.width, super.key});

  final WellyPose pose;
  final double width;

  static const double heightRatio = 1;

  @override
  Widget build(BuildContext context) {
    // 높이를 따로 정하지 않고 비율만 지켜서, 부모가 너비를 줄여도 정사각 틀이 유지되게 한다.
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: 1 / heightRatio,
        child: Image.asset(pose.assetPath, fit: BoxFit.contain, excludeFromSemantics: true),
      ),
    );
  }
}
