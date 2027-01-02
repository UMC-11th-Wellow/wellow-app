import 'package:flutter/painting.dart';

/// Figma 색 변수. 이름도 Figma와 같다(`surface/on_surface` → [onSurface]).
/// 화면에 쓰인 것만 옮겼다. 새 색이 필요하면 Figma 변수를 확인하고 여기에 추가한다.
abstract final class WellowColors {
  static const primary = Color(0xFFF55A00);
  static const primaryMid = Color(0xFFFF9B61);
  static const primaryLow = Color(0xFFFFFAF7);
  static const primaryHigh = Color(0xFFC94A00);
  static const onPrimary = Color(0xFFFFFFFF);
  static const secondary = Color(0xFFFFA938);

  static const surface = Color(0xFFFFFFFF);
  static const surfaceLow = Color(0xFFF4F5F6);
  static const surfaceLowest = Color(0xFFF9FAFA);
  static const surfaceUltimate = Color(0xFF121416);
  static const surfaceContainerHighest = Color(0xFF3B3E45);

  static const onSurface = Color(0xFF121416);
  static const onSurfaceLowest = Color(0xFFE9EAEC);
  static const onSurfaceContainerMid = Color(0xFFCDD0D5);
  static const onSurfaceContainerHigh = Color(0xFF8E949F);
  static const onSurfaceContainerHighest = Color(0xFF676D79);

  /// `Color/Peach`
  static const peach = Color(0xFFFFF4EA);

  /// `point color/red`
  static const pointRed = Color(0xFFE83A1F);

  // 버튼에 쓰인 `color/…` 변수. `color/bg/disabled` → [bgDisabled].
  static const bgDisabled = Color(0xFFF3F4F5);
  static const bgNeutralWeak = Color(0xFFF3F4F5);
  static const bgCriticalSolid = Color(0xFFFA342C);
  static const fgDisabled = Color(0xFFD1D3D8);
  static const fgNeutral = Color(0xFF1A1C20);
  static const fgOnCriticalSolid = Color(0xFFFFFFFF);

  /// `label-sub`. 머리줄 오른쪽 글자 버튼에 쓴다.
  static const labelSub = Color(0xFF46474C);

  // 시트 머리줄에 쓰인 변수. `label/strong` → [labelStrong].
  static const labelStrong = Color(0xFF000000);
  static const fillStrong = Color(0x2970737C);

  // 아래는 Figma 변수 없이 컴포넌트에 칠해진 색을 그대로 옮긴 것이다.
  // 디자이너가 변수로 만들면 이름을 그 변수에 맞춘다.

  /// `Wellow / Routine Badge` · Complete
  static const badgeDoneBg = Color(0xFFFFF0E6);
  static const badgeDoneFg = Color(0xFFB94300);

  /// `Wellow / Routine Badge` · Partial
  static const badgePartialBg = Color(0xFFFFF5CE);
  static const badgePartialFg = Color(0xFF825800);

  /// `Wellow / Routine Badge` · Unconfirmed
  static const badgeUnconfirmedBg = Color(0xFFF1F3F5);
  static const badgeUnconfirmedFg = Color(0xFF505966);

  /// F3-01 루틴 카드의 아이콘 바탕(`icon tile`)
  static const routineIconBg = Color(0xFFFFF5EB);

  /// F3-01 `체크 원` · partial 바탕, todo 테두리
  static const routineCheckPartialBg = Color(0xFFFFEBD6);
  static const routineCheckTodo = Color(0xFFC9CED6);

  /// `WF/TabBar`. 고른 탭은 아이콘과 글자가 같은 색이다.
  static const tabBorder = Color(0xFFD6D6D6);
  static const tabIcon = Color(0xFF8A8A8A);
  static const tabLabel = Color(0xFF6B6B6B);
  static const tabSelected = Color(0xFF1F1F1F);

  /// `Wellow V2 / Notice` · Price
  static const noticePriceBg = Color(0xFFFFF5EB);
}
