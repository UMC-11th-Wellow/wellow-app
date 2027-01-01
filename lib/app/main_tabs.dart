import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wellow_app/app/wellow_tab_bar.dart';

/// 하단 탭이 있는 화면의 틀. 탭마다 보던 화면을 그대로 남겨 둔다.
class MainTabs extends StatelessWidget {
  const MainTabs({required this.shell, super.key});

  final StatefulNavigationShell shell;

  /// 라우터의 `branches`와 순서가 같아야 한다.
  /// 기록(F6-01) 화면을 연결할 때 여기와 라우터에 함께 추가한다.
  static const tabs = [WellowTab.home, WellowTab.routine, WellowTab.my];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: WellowTabBar(
        current: tabs[shell.currentIndex],
        available: tabs,
        onSelect: (tab) {
          final index = tabs.indexOf(tab);
          // 지금 탭을 다시 누르면 그 탭의 첫 화면으로 간다.
          shell.goBranch(index, initialLocation: index == shell.currentIndex);
        },
      ),
    );
  }
}
