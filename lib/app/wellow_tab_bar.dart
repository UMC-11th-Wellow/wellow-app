import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/core/design/wellow_colors.dart';
import 'package:wellow_app/core/design/wellow_spacing.dart';
import 'package:wellow_app/core/design/wellow_text_styles.dart';
import 'package:wellow_app/core/l10n/generated/app_localizations.dart';

/// 하단 탭. 선언한 순서대로 보인다.
enum WellowTab {
  home('assets/icons/ic_tab_home.svg'),
  routine('assets/icons/ic_tab_routine.svg'),
  record('assets/icons/ic_tab_record.svg'),
  my('assets/icons/ic_tab_my.svg');

  const WellowTab(this.iconPath);

  final String iconPath;

  String label(AppLocalizations l10n) => switch (this) {
    home => l10n.tabHome,
    routine => l10n.tabRoutine,
    record => l10n.tabRecord,
    my => l10n.tabMy,
  };
}

/// Figma `WF/TabBar`. 화면 맨 아래에 붙는 탭 바.
class WellowTabBar extends StatelessWidget {
  const WellowTabBar({
    required this.current,
    required this.available,
    required this.onSelect,
    super.key,
  });

  final WellowTab current;

  /// 누를 수 있는 탭. 아직 화면이 없는 탭은 빼 둔다.
  final List<WellowTab> available;
  final ValueChanged<WellowTab> onSelect;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // 누를 때의 물결이 위쪽 선을 덮지 않게 선을 앞에 그린다.
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: WellowColors.tabBorder)),
      ),
      child: Material(
        color: WellowColors.surface,
        child: Row(
          children: [
            for (final tab in WellowTab.values)
              Expanded(
                child: _Tab(
                  tab: tab,
                  isSelected: tab == current,
                  onTap: available.contains(tab) ? () => onSelect(tab) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.isSelected, required this.onTap});

  final WellowTab tab;
  final bool isSelected;
  final VoidCallback? onTap;

  // Figma 값. 선 1과 아이콘 22, 간격 4, 글자 20을 더해 높이가 72가 된다.
  static const double _topPadding = 15.5;
  static const double _bottomPadding = 10.5;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) {
    final label = tab.label(AppLocalizations.of(context));
    return Semantics(
      button: true,
      selected: isSelected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.only(
            top: _topPadding,
            // 홈 바가 있으면 그만큼 띄운다.
            bottom: math.max(_bottomPadding, MediaQuery.viewPaddingOf(context).bottom),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                tab.iconPath,
                width: _iconSize,
                height: _iconSize,
                colorFilter: ColorFilter.mode(
                  isSelected ? WellowColors.tabSelected : WellowColors.tabIcon,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(height: WellowSpacing.s4),
              Text(
                label,
                // 고른 탭은 Figma에서 줄 높이도 다르지만, 글자가 움직이지 않게 굵기만 바꾼다.
                style: isSelected
                    ? WellowTextStyles.b11.copyWith(
                        color: WellowColors.tabSelected,
                        fontWeight: FontWeight.w700,
                      )
                    : WellowTextStyles.b11.copyWith(color: WellowColors.tabLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
