import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';

/// Figma `Wellow V2 / Sheet Action`. 화면 맨 아래에 붙는 버튼 자리.
/// 위쪽 16은 내용이 흰 바탕 속으로 사라지듯 그라데이션으로 덮고, 아래는 홈 바 여백을 둔다.
///
/// `Scaffold.bottomNavigationBar`에 넣고 `Scaffold(extendBody: true)`로 쓴다.
/// `extendBody`가 없으면 본문이 이 위젯 위에서 끝나서 그라데이션이 본문에 겹치지 않는다.
/// 이때 본문 맨 아래 내용이 버튼에 가리지 않도록 본문 아래쪽에 여백을 둔다.
class WellowBottomAction extends StatelessWidget {
  const WellowBottomAction({required this.child, super.key});

  /// 보통 [WellowButton] 하나.
  final Widget child;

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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: WellowSpacing.s16,
          width: double.infinity,
          child: DecoratedBox(decoration: BoxDecoration(gradient: _fade)),
        ),
        ColoredBox(
          color: WellowColors.surface,
          child: SafeArea(
            top: false,
            child: Padding(padding: const EdgeInsets.all(WellowSpacing.s16), child: child),
          ),
        ),
      ],
    );
  }
}
