import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// Figma `Wellow V2 / Header`. 왼쪽에 뒤로 가기 아이콘이 있는 높이 56의 머리줄.
/// 온보딩의 `건너뛰기`처럼 오른쪽 글자 버튼이 필요하면 [action]에 [WellowHeaderAction]을 넣는다.
/// `Scaffold.appBar`에 넣는다. 상태 표시줄만큼은 알아서 띄운다.
class WellowHeader extends StatelessWidget implements PreferredSizeWidget {
  const WellowHeader({required this.onBack, this.action, super.key});

  final VoidCallback onBack;
  final WellowHeaderAction? action;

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
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Semantics(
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
              ?action,
            ],
          ),
        ),
      ),
    );
  }
}

/// [WellowHeader] 오른쪽의 글자 버튼.
class WellowHeaderAction extends StatelessWidget {
  const WellowHeaderAction({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  static const double _tapSize = 48;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: _tapSize / 2,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: _tapSize, minHeight: _tapSize),
          child: Padding(
            // 머리줄 여백 4와 더해 글자가 Figma처럼 오른쪽 16에 온다.
            padding: const EdgeInsets.symmetric(horizontal: WellowSpacing.s12),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(label, style: WellowTextStyles.t7.copyWith(color: WellowColors.labelSub)),
            ),
          ),
        ),
      ),
    );
  }
}
