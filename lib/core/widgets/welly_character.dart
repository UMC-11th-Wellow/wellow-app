import 'package:material_ui/material_ui.dart';

/// 웰리 포즈 9종. 이미지는 Figma `07 웰리 캐릭터 · 포즈 에셋`의 원본을 그대로 쓴다.
enum WellyPose {
  front('assets/images/img_welly_front.png'),
  greet('assets/images/img_welly_greet.png'),
  cheer('assets/images/img_welly_cheer.png'),
  meditate('assets/images/img_welly_meditate.png'),
  sleep('assets/images/img_welly_sleep.png'),
  tilt('assets/images/img_welly_tilt.png'),
  listen('assets/images/img_welly_listen.png'),
  read('assets/images/img_welly_read.png'),
  stretch('assets/images/img_welly_stretch.png');

  const WellyPose(this.assetPath);

  final String assetPath;
}

/// 웰리 캐릭터. Figma 컴포넌트(`웰리/정면` 등)처럼 너비:높이 10:11 틀 안에 원본을 맞춰 넣는다.
/// 꾸밈 그림이라 VoiceOver는 읽지 않는다. 뜻이 있는 글은 옆의 문구로 전한다.
class WellyCharacter extends StatelessWidget {
  const WellyCharacter({required this.pose, required this.width, super.key});

  final WellyPose pose;
  final double width;

  static const double heightRatio = 1.1;

  @override
  Widget build(BuildContext context) {
    // 높이를 따로 정하지 않고 비율만 지켜서, 부모가 너비를 줄여도 10:11 틀이 유지되게 한다.
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: 1 / heightRatio,
        child: Image.asset(pose.assetPath, fit: BoxFit.contain, excludeFromSemantics: true),
      ),
    );
  }
}
