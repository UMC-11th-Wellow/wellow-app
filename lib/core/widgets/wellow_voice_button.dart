import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `Voice`. 대사 카드에서 목소리를 듣거나 멈추는 44 동그란 버튼.
/// 멈춰 있으면 재생 ▶, 나오는 중이면 정지 ‖를 보여 준다.
class WellowVoiceButton extends StatelessWidget {
  const WellowVoiceButton({required this.isPlaying, required this.onPressed, super.key});

  final bool isPlaying;
  final VoidCallback? onPressed;

  static const playAsset = 'assets/icons/ic_voice_play.svg';
  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: isPlaying ? l10n.voicePause : l10n.voicePlay,
      excludeSemantics: true,
      onTap: onPressed,
      child: Material(
        color: WellowColors.primaryLow,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: isPlaying ? const _PauseMark() : SvgPicture.asset(playAsset),
          ),
        ),
      ),
    );
  }
}

/// Figma `State=Pause`의 막대 두 개(4×16, 간격 4).
class _PauseMark extends StatelessWidget {
  const _PauseMark();

  @override
  Widget build(BuildContext context) {
    const bar = DecoratedBox(
      decoration: BoxDecoration(
        color: WellowColors.primaryHigh,
        borderRadius: BorderRadius.all(Radius.circular(2)),
      ),
      child: SizedBox(width: 4, height: 16),
    );
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        bar,
        SizedBox(width: WellowSpacing.s4),
        bar,
      ],
    );
  }
}
