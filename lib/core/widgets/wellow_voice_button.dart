import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma F1-05·F7-03 대사 카드의 `목소리 듣기`·`멈추기` 글자 버튼(132×44).
/// 멈춰 있으면 "▶ 목소리 듣기", 나오는 중이면 "‖ 멈추기"를 보여 준다.
/// (Figma의 44 동그란 `Voice`는 모든 화면에서 숨겨져 있어 쓰지 않는다.)
class WellowVoiceButton extends StatelessWidget {
  const WellowVoiceButton({required this.isPlaying, required this.onPressed, super.key});

  final bool isPlaying;
  final VoidCallback? onPressed;

  static const playAsset = 'assets/icons/ic_play.svg';
  static const double minWidth = 132;
  static const double minHeight = 44;

  // Figma는 아이콘(12)과 글자 사이가 10이다. 간격 토큰에 없어 그대로 쓴다.
  static const double _gap = 10;
  static const _radius = BorderRadius.all(Radius.circular(19));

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
        type: MaterialType.transparency,
        borderRadius: _radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: minWidth, minHeight: minHeight),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: 12,
                  child: isPlaying ? const _PauseMark() : const _PlayMark(),
                ),
                const SizedBox(width: _gap),
                Text(
                  isPlaying ? l10n.voiceStop : l10n.voicePlay,
                  style: WellowTextStyles.t7.copyWith(color: WellowColors.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma `Polygon`. 위를 향한 삼각형(12칸의 위쪽 3/4)을 90° 돌려 오른쪽을 향하게 한다.
class _PlayMark extends StatelessWidget {
  const _PlayMark();

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: 1,
      child: Align(
        alignment: Alignment.topCenter,
        child: SvgPicture.asset(WellowVoiceButton.playAsset, width: 10.3923, height: 9),
      ),
    );
  }
}

/// Figma `일시 정지`. 3×12 막대 두 개, 사이 3.
class _PauseMark extends StatelessWidget {
  const _PauseMark();

  @override
  Widget build(BuildContext context) {
    const bar = DecoratedBox(
      decoration: BoxDecoration(
        color: WellowColors.primary,
        borderRadius: BorderRadius.all(Radius.circular(1)),
      ),
      child: SizedBox(width: 3, height: 12),
    );
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [bar, SizedBox(width: 3), bar],
    );
  }
}
