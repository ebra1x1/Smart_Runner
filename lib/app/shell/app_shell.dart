import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_runner/app/router/route_names.dart';
import 'package:smart_runner/app/shell/provisional_menu_button.dart';
import 'package:smart_runner/core/localization/l10n_extension.dart';

/// Navigation shell for the three confirmed sections: Today, Cards, Follow-ups.
/// Uses a bottom bar on narrow screens and a rail on wide ones. Each tab keeps
/// its own navigation state.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const double _wideBreakpoint = 720;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final destinations = <_ShellDestination>[
      _ShellDestination(
        icon: Icons.today_outlined,
        selectedIcon: Icons.today,
        label: l10n.navToday,
      ),
      _ShellDestination(
        icon: Icons.credit_card_outlined,
        selectedIcon: Icons.credit_card,
        label: l10n.navCards,
      ),
      _ShellDestination(
        icon: Icons.notifications_none,
        selectedIcon: Icons.notifications,
        label: l10n.navFollowUps,
      ),
    ];
    final currentIndex = navigationShell.currentIndex;

    void select(int index) =>
        navigationShell.goBranch(index, initialLocation: index == currentIndex);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= _wideBreakpoint;
        return Scaffold(
          appBar: AppBar(
            title: Text(destinations[currentIndex].label),
            actions: const [ProvisionalMenuButton()],
          ),
          floatingActionButton: currentIndex == 1
              ? FloatingActionButton(
                  tooltip: l10n.titleManualCustody,
                  onPressed: () => context.pushNamed(RouteNames.manualCustody),
                  child: const Icon(Icons.swap_horiz_outlined),
                )
              : null,
          body: isWide
              ? Row(
                  children: [
                    NavigationRail(
                      selectedIndex: currentIndex,
                      onDestinationSelected: select,
                      labelType: NavigationRailLabelType.all,
                      destinations: [
                        for (final d in destinations)
                          NavigationRailDestination(
                            icon: Icon(d.icon),
                            selectedIcon: Icon(d.selectedIcon),
                            label: Text(d.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: navigationShell),
                  ],
                )
              : navigationShell,
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: currentIndex,
                  onDestinationSelected: select,
                  destinations: [
                    for (final d in destinations)
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

class _ShellDestination {
  const _ShellDestination({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}
