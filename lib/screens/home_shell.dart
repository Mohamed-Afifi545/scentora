import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/update_dialog.dart';
import 'add_edit_perfume_screen.dart';
import 'categories_screen.dart';
import 'insights_screen.dart';
import 'layering_studio_screen.dart';
import 'pick_for_me_screen.dart';
import 'settings_sheet.dart';
import 'wardrobe_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _scheduledUpdateCheck = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_scheduledUpdateCheck) {
      _scheduledUpdateCheck = true;
      final state = AppStateScope.of(context);
      Future.microtask(() => state.checkForUpdates(silent: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final isBoutique = state.isBoutiqueStyle;

    Widget headerPill({required Widget child, required VoidCallback onTap}) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: 5),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            height: 34,
            constraints: const BoxConstraints(minWidth: 34),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      );
    }

    final pages = [
      const WardrobeScreen(),
      CategoriesScreen(
        onSelectCategory: (catId) {
          state.setCategoryFilter(catId);
          setState(() => _tabIndex = 0);
        },
      ),
      const LayeringStudioScreen(),
      const PickForMeScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/logo.png',
                width: 34,
                height: 34,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    strings.appSubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: isBoutique
            ? [
                headerPill(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InsightsScreen()),
                  ),
                  child: const Text('📊', style: TextStyle(fontSize: 15)),
                ),
                headerPill(
                  onTap: state.toggleLanguage,
                  child: Text(
                    state.isArabic ? 'EN' : 'عربي',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                headerPill(
                  onTap: state.toggleDarkMode,
                  child: Text(
                    state.isDarkMode ? '☀️' : '🌙',
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                headerPill(
                  onTap: () => showSettingsSheet(context),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Text('⚙️', style: TextStyle(fontSize: 15)),
                      if (state.isSignedInToGoogle)
                        Positioned(
                          top: -3,
                          right: -3,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: state.isCloudSyncing
                                  ? Colors.amber
                                  : Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.surface,
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
              ]
            : [
                IconButton(
                  tooltip: strings.t('Wardrobe DNA & SOTD', 'بصمة خزانتك وعطر اليوم'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const InsightsScreen()),
                  ),
                  icon: const Icon(Icons.insights_rounded),
                ),
                TextButton(
                  onPressed: state.toggleLanguage,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(44, 36),
                  ),
                  child: Text(
                    state.isArabic ? 'EN' : 'عربي',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: strings.appearance,
                  onPressed: state.toggleDarkMode,
                  icon: Icon(
                    state.isDarkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
                IconButton(
                  tooltip: strings.settings,
                  onPressed: () => showSettingsSheet(context),
                  icon: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.tune_rounded),
                      if (state.isSignedInToGoogle)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: state.isCloudSyncing
                                  ? Colors.amber
                                  : Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
      ),
      body: Column(
        children: [
          if (state.shouldShowUpdateBanner && state.availableUpdate != null)
            Material(
              color: theme.colorScheme.primary.withValues(alpha: 0.13),
              child: InkWell(
                onTap: () => showUpdateDialog(context, state.availableUpdate!),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: theme.colorScheme.primary.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.new_releases_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          strings.t(
                            'Scentora v${state.availableUpdate!.latestVersion} is available!',
                            'تحديث جديد لسينتورا v${state.availableUpdate!.latestVersion} متاح الآن!',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          strings.t('Update', 'تحديث'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        onTap: state.dismissUpdateBanner,
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: pages,
            ),
          ),
        ],
      ),
      floatingActionButton: _tabIndex <= 1
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddEditPerfumeScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(strings.addPerfume),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: isBoutique
            ? [
                NavigationDestination(
                  icon: const Text('🧴', style: TextStyle(fontSize: 20)),
                  label: strings.navWardrobe,
                ),
                NavigationDestination(
                  icon: const Text('🏷️', style: TextStyle(fontSize: 20)),
                  label: strings.navCategories,
                ),
                NavigationDestination(
                  icon: const Text('✨', style: TextStyle(fontSize: 20)),
                  label: strings.navLayering,
                ),
                NavigationDestination(
                  icon: const Text('🎯', style: TextStyle(fontSize: 20)),
                  label: strings.navPickForMe,
                ),
              ]
            : [
                NavigationDestination(
                  icon: const Icon(Icons.spa_outlined),
                  selectedIcon: const Icon(Icons.spa_rounded),
                  label: strings.navWardrobe,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.grid_view_outlined),
                  selectedIcon: const Icon(Icons.grid_view_rounded),
                  label: strings.navCategories,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.layers_outlined),
                  selectedIcon: const Icon(Icons.layers_rounded),
                  label: strings.navLayering,
                ),
                NavigationDestination(
                  icon: const Icon(Icons.auto_awesome_outlined),
                  selectedIcon: const Icon(Icons.auto_awesome_rounded),
                  label: strings.navPickForMe,
                ),
              ],
      ),
    );
  }
}
