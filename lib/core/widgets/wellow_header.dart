import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `Wellow V2 / Header`. 왼쪽에 뒤로 가기 아이콘만 있는 높이 56의 머리줄.
/// `Scaffold.appBar`에 넣는다. 상태 표시줄만큼은 알아서 띄운다.
class WellowHeader extends StatelessWidget implements PreferredSizeWidget {
  const WellowHeader({required this.onBack, super.key});

  final VoidCallback onBack;

  static const double height = 56;
  static const iconAsset = 'assets/icons/ic_back.svg';

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: height,
        child: Padding(
          // 누르는 영역 48 안에서 아이콘 24가 Figma처럼 왼쪽 16에 오게 한다.
          padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: AppLocalizations.of(context).commonBack,
              excludeSemantics: true,
              // 자식의 탭 동작이 가려지므로 VoiceOver 두 번 탭도 여기서 받는다.
              onTap: onBack,
              child: InkResponse(
                onTap: onBack,
                radius: 24,
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(child: SvgPicture.asset(iconAsset, width: 24, height: 24)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
