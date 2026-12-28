import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `기념품/…` 4종. 그림은 Figma 원본 SVG를 그대로 쓴다.
enum WellowSouvenirKind {
  leafBookmark('assets/souvenirs/souvenir_leaf_bookmark.svg'),
  shinyPebble('assets/souvenirs/souvenir_shiny_pebble.svg'),
  warmTeacup('assets/souvenirs/souvenir_warm_teacup.svg'),
  fourLeafClover('assets/souvenirs/souvenir_four_leaf_clover.svg');

  const WellowSouvenirKind(this.asset);

  final String asset;
}

/// Figma `Collectible`. 옅은 주황 원 안에 기념품 그림.
///
/// 원본 컴포넌트는 64지만 화면마다 크기를 바꿔 쓴다(F7-05 기념품함 72, F7-05a 홈 꾸미기 약 44).
/// 그림은 원 지름의 0.625배(64일 때 40, 72일 때 45)다.
class WellowSouvenir extends StatelessWidget {
  const WellowSouvenir({required this.kind, this.size = defaultSize, super.key});

  final WellowSouvenirKind kind;

  /// 원 지름.
  final double size;

  static const double defaultSize = 64;
  static const double _iconRatio = 40 / 64;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = switch (kind) {
      WellowSouvenirKind.leafBookmark => l10n.souvenirLeafBookmark,
      WellowSouvenirKind.shinyPebble => l10n.souvenirShinyPebble,
      WellowSouvenirKind.warmTeacup => l10n.souvenirWarmTeacup,
      WellowSouvenirKind.fourLeafClover => l10n.souvenirFourLeafClover,
    };
    return Semantics(
      image: true,
      label: name,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: WellowColors.primaryLow, shape: BoxShape.circle),
        child: SvgPicture.asset(
          kind.asset,
          width: size * _iconRatio,
          height: size * _iconRatio,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
