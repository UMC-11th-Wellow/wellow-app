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

/// Figma `Collectible`. 옅은 주황 64 원 안에 40 기념품 그림.
class WellowSouvenir extends StatelessWidget {
  const WellowSouvenir({required this.kind, super.key});

  final WellowSouvenirKind kind;

  static const double size = 64;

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
        child: SvgPicture.asset(kind.asset, width: 40, height: 40, excludeFromSemantics: true),
      ),
    );
  }
}
