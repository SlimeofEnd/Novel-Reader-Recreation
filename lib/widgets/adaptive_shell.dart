import 'package:material_ui/material_ui.dart';
import '../models/reader_settings.dart';
import '../state/app_controller.dart';
import '../theme/arc_theme.dart';

class NavTabMeta {
  const NavTabMeta(this.id, this.label, this.icon, this.selectedIcon);
  final NavTabId id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const Map<NavTabId, NavTabMeta> kNavTabCatalog = {
  NavTabId.library: NavTabMeta(
    NavTabId.library,
    'Library',
    Icons.auto_stories_outlined,
    Icons.auto_stories,
  ),
  NavTabId.books: NavTabMeta(
    NavTabId.books,
    'Books',
    Icons.menu_book_outlined,
    Icons.menu_book,
  ),
  NavTabId.importTab: NavTabMeta(
    NavTabId.importTab,
    'Import',
    Icons.add_link_outlined,
    Icons.add_link,
  ),
  NavTabId.listen: NavTabMeta(
    NavTabId.listen,
    'Listen',
    Icons.headphones_outlined,
    Icons.headphones,
  ),
  NavTabId.stats: NavTabMeta(
    NavTabId.stats,
    'Stats',
    Icons.insights_outlined,
    Icons.insights,
  ),
  NavTabId.settings: NavTabMeta(
    NavTabId.settings,
    'Settings',
    Icons.tune_outlined,
    Icons.tune,
  ),
};

class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.controller,
    required this.palette,
    required this.body,
    this.miniPlayer,
  });

  final AppController controller;
  final ArcPalette palette;
  final Widget body;
  final Widget? miniPlayer;

  @override
  Widget build(BuildContext context) {
    final tabs = controller.settings.visibleTabs;
    final currentIdx = tabs.indexOf(controller.activeTab).clamp(0, tabs.length - 1);
    final isWide = MediaQuery.sizeOf(context).width >= 840;

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            Container(
              width: 88,
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(right: BorderSide(color: palette.border)),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/app_icon.jpg',
                        width: 44,
                        height: 44,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Lumen',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textSecondary,
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: NavigationRail(
                        backgroundColor: Colors.transparent,
                        indicatorColor: palette.accentSoft,
                        selectedIndex: currentIdx,
                        labelType: NavigationRailLabelType.all,
                        selectedIconTheme:
                            IconThemeData(color: palette.accent, size: 22),
                        unselectedIconTheme:
                            IconThemeData(color: palette.textSecondary, size: 21),
                        selectedLabelTextStyle: TextStyle(
                          color: palette.accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                        unselectedLabelTextStyle: TextStyle(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w500,
                          fontSize: 11,
                        ),
                        onDestinationSelected: (i) =>
                            controller.setTab(tabs[i]),
                        destinations: tabs.map((id) {
                          final m = kNavTabCatalog[id]!;
                          return NavigationRailDestination(
                            icon: Icon(m.icon),
                            selectedIcon: Icon(m.selectedIcon),
                            label: Text(m.label),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: body),
                  ?miniPlayer,
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: body),
          ?miniPlayer,
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: palette.border)),
        ),
        child: NavigationBar(
          height: 66,
          selectedIndex: currentIdx,
          onDestinationSelected: (i) => controller.setTab(tabs[i]),
          destinations: tabs.map((id) {
            final m = kNavTabCatalog[id]!;
            return NavigationDestination(
              icon: Icon(m.icon),
              selectedIcon: Icon(m.selectedIcon),
              label: m.label,
            );
          }).toList(),
        ),
      ),
    );
  }
}
