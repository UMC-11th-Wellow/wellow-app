import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';

/// 화면 맨 아래에 붙는 버튼 자리. `Scaffold.bottomNavigationBar`에 넣는다.
/// 여백은 V2 온보딩 화면(F1-08)을 따른다: 좌우 20, 버튼 위 16, 아래는 홈 바만큼.
/// 키보드가 올라오면 버튼을 키보드 바로 위 16에 올린다(F1-04a).
///
/// 위쪽에는 `Sheet Action`의 그라데이션 16을 자리를 차지하지 않게 본문 위에 겹쳐 그려,
/// 스크롤되는 내용이 흰 바탕 속으로 사라지듯 보이게 한다.
class WellowBottomAction extends StatelessWidget {
  const WellowBottomAction({required this.child, super.key});

  /// 보통 [WellowButton] 하나.
  final Widget child;

  @visibleForTesting
  static const fadeKey = Key('wellowBottomActionFade');

  // Figma 개발 코멘트의 Gradient Ease(0.25, 0.1, 0.25, 1) 곡선을 따라 투명에서 흰색으로 바뀐다.
  static final _fade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      for (var i = 0; i <= 8; i++)
        WellowColors.surface.withValues(alpha: Curves.ease.transform(i / 8)),
    ],
    stops: [for (var i = 0; i <= 8; i++) i / 8],
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // 키보드 위 16과 홈 바(홈 바가 없는 기기는 16) 중 큰 값.
    // 키보드가 올라오는 중에도 버튼이 홈 바 여백 아래로 내려가지 않는다.
    // 홈 바는 viewPadding에서 읽는다. iOS는 키보드가 있으면 padding의 홈 바 몫을 0으로 줄인다.
    final bottom = math.max(
      media.viewInsets.bottom + WellowSpacing.s16,
      math.max(media.viewPadding.bottom, WellowSpacing.s16),
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          key: fadeKey,
          left: 0,
          right: 0,
          top: -WellowSpacing.s16,
          height: WellowSpacing.s16,
          child: IgnorePointer(
            child: DecoratedBox(decoration: BoxDecoration(gradient: _fade)),
          ),
        ),
        ColoredBox(
          color: WellowColors.surface,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              WellowSpacing.s20,
              WellowSpacing.s16,
              WellowSpacing.s20,
              bottom,
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
