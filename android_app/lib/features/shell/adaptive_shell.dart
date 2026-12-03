import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../voice/voice_sheet.dart';

/// Adaptive Shell providing responsive layout:
/// - Screen width > 600: NavigationRail on left
/// - Screen width <= 600: Notched BottomAppBar with centerDocked Mic FAB
class AdaptiveShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AdaptiveShell({
    super.key,
    required this.navigationShell,
  });

  void _onDestinationSelected(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _handleMicTap(BuildContext context) {
    HapticFeedback.mediumImpact();
    showVoiceSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KhataColors>() ?? KhataColors.light;
    final l10n = AppLocalizations.of(context)!;
    final selectedIndex = navigationShell.currentIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 600;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  backgroundColor: colors.surface,
                  indicatorColor: colors.focusLight,
                  selectedIconTheme: IconThemeData(color: colors.focus),
                  unselectedIconTheme: IconThemeData(color: colors.ink.withAlpha(160)),
                  selectedLabelTextStyle: TextStyle(
                    color: colors.focus,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    color: colors.ink.withAlpha(160),
                    fontSize: 12,
                  ),
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16.0),
                    child: FloatingActionButton(
                      key: const Key('mic_fab_rail'),
                      heroTag: 'mic_fab_rail',
                      onPressed: () => _handleMicTap(context),
                      backgroundColor: colors.ink,
                      foregroundColor: colors.paper,
                      tooltip: l10n.voice_startRecording,
                      child: const Icon(Icons.mic, size: 26),
                    ),
                  ),
                  destinations: [
                    NavigationRailDestination(
                      icon: const Icon(Icons.dashboard_outlined),
                      selectedIcon: const Icon(Icons.dashboard),
                      label: Text(l10n.nav_dashboard),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.people_outline),
                      selectedIcon: const Icon(Icons.people),
                      label: Text(l10n.nav_people),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.delete_outline),
                      selectedIcon: const Icon(Icons.delete),
                      label: Text(l10n.nav_trash),
                    ),
                    NavigationRailDestination(
                      icon: const Icon(Icons.settings_outlined),
                      selectedIcon: const Icon(Icons.settings),
                      label: Text(l10n.nav_settings),
                    ),
                  ],
                ),
                VerticalDivider(width: 1, thickness: 1, color: colors.rule),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: navigationShell,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final isKeyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

        // Mobile layout: Notched BottomAppBar + centerDocked Mic FAB
        return Scaffold(
          resizeToAvoidBottomInset: false,
          body: navigationShell,
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          floatingActionButton: isKeyboardOpen
              ? null
              : FloatingActionButton(
                  key: const Key('mic_fab_mobile'),
                  heroTag: 'mic_fab_mobile',
                  onPressed: () => _handleMicTap(context),
                  backgroundColor: colors.ink,
                  foregroundColor: colors.paper,
                  elevation: 4,
                  shape: const CircleBorder(),
                  tooltip: l10n.voice_startRecording,
                  child: const Icon(Icons.mic, size: 28),
                ),
          bottomNavigationBar: isKeyboardOpen
              ? null
              : BottomAppBar(
            shape: const CircularNotchedRectangle(),
            notchMargin: 8.0,
            color: colors.surface,
            elevation: 8,
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: SizedBox(
              height: 60,
              child: Row(
                children: [
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.dashboard_outlined,
                      activeIcon: Icons.dashboard,
                      label: l10n.nav_dashboard,
                      isSelected: selectedIndex == 0,
                      onTap: () => _onDestinationSelected(0),
                      colors: colors,
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.people_outline,
                      activeIcon: Icons.people,
                      label: l10n.nav_people,
                      isSelected: selectedIndex == 1,
                      onTap: () => _onDestinationSelected(1),
                      colors: colors,
                    ),
                  ),
                  const SizedBox(width: 48), // gap for centerDocked Mic FAB
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.delete_outline,
                      activeIcon: Icons.delete,
                      label: l10n.nav_trash,
                      isSelected: selectedIndex == 2,
                      onTap: () => _onDestinationSelected(2),
                      colors: colors,
                    ),
                  ),
                  Expanded(
                    child: _BottomNavItem(
                      icon: Icons.settings_outlined,
                      activeIcon: Icons.settings,
                      label: l10n.nav_settings,
                      isSelected: selectedIndex == 3,
                      onTap: () => _onDestinationSelected(3),
                      colors: colors,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final KhataColors colors;

  const _BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? colors.focus : colors.ink.withAlpha(150);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isSelected ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
