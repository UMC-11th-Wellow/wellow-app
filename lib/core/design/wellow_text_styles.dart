import 'package:flutter/painting.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';

/// Figma 글자 스타일(`Title/T3` → [t3]). 화면에 쓰인 것만 옮겼다.
abstract final class WellowTextStyles {
  static const fontFamily = 'Pretendard';

  static final t2 = _style(24, 32, FontWeight.w600);
  static final t3 = _style(20, 28, FontWeight.w600);
  static final t4 = _style(18, 32, FontWeight.w600);
  static final t6 = _style(16, 24, FontWeight.w600);
  static final t7 = _style(14, 20, FontWeight.w600);
  static final t8 = _style(13, 20, FontWeight.w600);

  // 디자인 시스템 Typography의 `Title/UI/30 Bold · 145%`, `Title/UI/19 Regular · 145%`. 시각 고르기에 쓴다.
  static final titleUi30Bold = _style(30, 30 * 1.45, FontWeight.w700);
  static final titleUi19Regular = _style(19, 19 * 1.45, FontWeight.w400);

  static final b5 = _style(16, 24, FontWeight.w400);
  static final b7 = _style(14, 20, FontWeight.w400);
  static final b8 = _style(13, 20, FontWeight.w400);
  static final b9 = _style(12, 20, FontWeight.w600);
  static final b10 = _style(12, 20, FontWeight.w400);
  static final b11 = _style(11, 20, FontWeight.w400);

  static TextStyle _style(double size, double lineHeight, FontWeight weight) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: 0,
    color: WellowColors.onSurface,
  );
}
