import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `Wellow V2 / Sheet Navigation`. 아래에서 올라오는 시트의 맨 위.
/// 손잡이, 가운데 제목, 오른쪽 닫기 `✕`가 있다. 배경은 시트가 칠한다.
class WellowSheetHeader extends StatelessWidget {
  const WellowSheetHeader({required this.title, required this.onClose, super.key});

  final String title;
  final VoidCallback onClose;

  static const iconAsset = 'assets/icons/ic_close.svg';
  static const double _handleAreaHeight = 12;
  static const double _barHeight = 56;
  static const double _tapSize = 48;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(
          height: _handleAreaHeight,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: WellowColors.fillStrong,
                borderRadius: BorderRadius.all(Radius.circular(1000)),
              ),
              child: SizedBox(width: 40, height: 5),
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _barHeight),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 닫기 버튼 자리만큼 양쪽을 비워 제목이 가운데에 오고 버튼과 겹치지 않게 한다.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s4 + _tapSize),
                child: Text(
                  title,
                  // 글자를 키우면 두 줄까지 쓴다(컨벤션 8절).
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: WellowTextStyles.t6.copyWith(color: WellowColors.labelStrong),
                ),
              ),
              Positioned(
                // 누르는 영역 48 안에서 아이콘 24가 Figma처럼 오른쪽 16에 오게 한다.
                right: WellowSpacing.s4,
                child: Semantics(
                  button: true,
                  label: AppLocalizations.of(context).commonClose,
                  excludeSemantics: true,
                  // 자식의 탭 동작이 가려지므로 VoiceOver 두 번 탭도 여기서 받는다.
                  onTap: onClose,
                  child: InkResponse(
                    onTap: onClose,
                    radius: _tapSize / 2,
                    child: SizedBox.square(
                      dimension: _tapSize,
                      child: Center(child: SvgPicture.asset(iconAsset, width: 24, height: 24)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
