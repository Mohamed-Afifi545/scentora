import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../widgets/freeform_closet_view.dart';
import '../widgets/perfume_bottle_art.dart';
import '../widgets/perfume_card.dart';
import '../widgets/share_shelf_card.dart';
import 'add_edit_perfume_screen.dart';
import 'closet_map_screen.dart';
import 'compare_perfumes_screen.dart';
import 'notes_and_gaps_screen.dart';
import 'perfume_detail_screen.dart';
import 'scent_wheel_screen.dart';
import 'seasonal_swap_screen.dart';
import 'travel_capsule_screen.dart';

class WardrobeScreen extends StatefulWidget {
  const WardrobeScreen({super.key});

  @override
  State<WardrobeScreen> createState() => _WardrobeScreenState();
}

class _WardrobeScreenState extends State<WardrobeScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isClosetDragging = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showSortSheet(BuildContext context, AppState state) async {
    final s = state.strings;
    final options = <(String, String, IconData)>[
      ('newest', s.t('Newest Added', 'الأحدث إضافة'), Icons.schedule_rounded),
      ('compliments', s.t('Most Complimented 👏', 'الأكثر إطراءً 👏'), Icons.favorite_outline_rounded),
      ('longevity', s.t('Longest Lasting', 'الأكثر ثباتاً'), Icons.bolt_rounded),
      ('fill_low', s.t('Lowest Bottle Fill', 'الأقل كمية في الإزازة'), Icons.water_drop_outlined),
      if (!state.hidePrices)
        ('price_high', s.t('Highest Price', 'الأعلى سعراً'), Icons.payments_outlined),
      ('name', s.t('Alphabetical (A–Z)', 'ترتيب أبجدي'), Icons.sort_by_alpha_rounded),
    ];

    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  s.t('Sort Wardrobe', 'ترتيب الخزانة'),
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ),
            ),
            ...options.map((opt) {
              final sel = state.sortBy == opt.$1;
              return ListTile(
                leading: Icon(
                  opt.$3,
                  color: sel ? Theme.of(ctx).colorScheme.primary : null,
                ),
                title: Text(
                  opt.$2,
                  style: TextStyle(
                    fontWeight: sel ? FontWeight.w800 : FontWeight.w500,
                    color: sel ? Theme.of(ctx).colorScheme.primary : null,
                  ),
                ),
                trailing: sel
                    ? Icon(Icons.check_rounded,
                        color: Theme.of(ctx).colorScheme.primary)
                    : null,
                onTap: () {
                  state.setSortBy(opt.$1);
                  Navigator.pop(ctx);
                },
              );
            }),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final filtered = state.filteredPerfumes;
    final trayList = state.trayPerfumes;
    final showTrayBanner = trayList.isNotEmpty &&
        !state.wishlistOnly &&
        !state.trayOnly &&
        !state.archiveOnly &&
        state.searchQuery.trim().isEmpty &&
        state.selectedCategoryId == null &&
        state.selectedNoteFilter == null;

    if (_searchController.text != state.searchQuery) {
      _searchController.value = TextEditingValue(
        text: state.searchQuery,
        selection: TextSelection.collapsed(offset: state.searchQuery.length),
      );
    }

    return CustomScrollView(
      physics: _isClosetDragging
          ? const NeverScrollableScrollPhysics()
          : null,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Search Bar + Smart Sort + Boutique Shelf Toggle
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: state.setSearchQuery,
                        decoration: InputDecoration(
                          hintText: strings.searchHint,
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: state.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _searchController.clear();
                                    state.setSearchQuery('');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton.outlined(
                      tooltip: strings.t('Sort', 'ترتيب'),
                      onPressed: () => _showSortSheet(context, state),
                      icon: Icon(
                        Icons.swap_vert_rounded,
                        color: state.sortBy != 'newest'
                            ? theme.colorScheme.primary
                            : null,
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton.outlined(
                      tooltip: state.isShelfView
                          ? strings.t('Card Grid View', 'عرض الكروت')
                          : strings.t('Boutique Shelf View', 'عرض الأرفف الفخمة'),
                      onPressed: state.toggleShelfView,
                      icon: Icon(
                        state.isShelfView
                            ? Icons.grid_view_rounded
                            : Icons.shelves,
                        color: state.isShelfView
                            ? theme.colorScheme.primary
                            : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Quick Luxury Tools Strip (Closet Map · Wheel · Compare · Travel · Notes & Gaps · Share Shelf)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      _ToolShortcutChip(
                        emoji: '🗄️',
                        icon: Icons.shelves,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Closet Map', 'خريطة الدولاب'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ClosetMapScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ToolShortcutChip(
                        emoji: '🔄',
                        icon: Icons.swap_vert_circle_outlined,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Seasonal Swap', 'التبديل الموسمي'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SeasonalSwapScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ToolShortcutChip(
                        emoji: '🎡',
                        icon: Icons.casino_outlined,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Spin Wheel', 'عجلة الحظ'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ScentWheelScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ToolShortcutChip(
                        emoji: '⚖️',
                        icon: Icons.compare_arrows_rounded,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Compare', 'مقارنة'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ComparePerfumesScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ToolShortcutChip(
                        emoji: '🧳',
                        icon: Icons.luggage_outlined,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Travel Bag', 'حقيبة السفر'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TravelCapsuleScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ToolShortcutChip(
                        emoji: '🌿',
                        icon: Icons.local_florist_outlined,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Notes & Gaps', 'النوتات والفجوات'),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotesAndGapsScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _ToolShortcutChip(
                        emoji: '🖼️',
                        icon: Icons.collections_outlined,
                        useEmoji: state.isBoutiqueStyle,
                        label: strings.t('Share Shelf', 'صورة الرف'),
                        onTap: () => showShareShelfCard(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Active Note Filter Banner
                if (state.selectedNoteFilter != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InputChip(
                      avatar: const Icon(Icons.local_florist_outlined, size: 16),
                      label: Text(
                        '${strings.t("Note", "النوتة")}: ${ScentTranslator.note(state.selectedNoteFilter!, state.isArabic)}',
                      ),
                      onDeleted: () => state.setNoteFilter(null),
                    ),
                  ),

                // Horizontal Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      _FilterPill(
                        label: '${strings.allFilter} (${state.ownedPerfumes.length})',
                        selected: !state.favoritesOnly &&
                            !state.wishlistOnly &&
                            !state.trayOnly &&
                            !state.archiveOnly &&
                            state.selectedCategoryId == null,
                        onTap: () {
                          state.setArchiveOnly(false);
                          state.setWishlistOnly(false);
                          state.setFavoritesOnly(false);
                          state.setTrayOnly(false);
                          state.setCategoryFilter(null);
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        icon: Icons.auto_awesome_outlined,
                        iconColor: state.trayOnly
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        label:
                            '${strings.t("My Tray", "صينية الشهر")} (${trayList.length})',
                        selected: state.trayOnly,
                        onTap: () {
                          final next = !state.trayOnly;
                          if (next) state.setWishlistOnly(false);
                          state.setTrayOnly(next);
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        icon: Icons.favorite_rounded,
                        iconColor: state.favoritesOnly
                            ? const Color(0xFFC95A74)
                            : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        label:
                            '${strings.favoritesFilter} (${state.ownedPerfumes.where((p) => p.isFavorite).length})',
                        selected: state.favoritesOnly,
                        onTap: () {
                          final next = !state.favoritesOnly;
                          if (next) {
                            state.setWishlistOnly(false);
                            state.setArchiveOnly(false);
                          }
                          state.setFavoritesOnly(next);
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        icon: Icons.shopping_bag_outlined,
                        iconColor: state.wishlistOnly
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        label:
                            '${strings.wishlistFilter} (${state.wishlistPerfumes.length})',
                        selected: state.wishlistOnly,
                        onTap: () {
                          final next = !state.wishlistOnly;
                          state.setWishlistOnly(next);
                          if (next) {
                            state.setArchiveOnly(false);
                            state.setFavoritesOnly(false);
                            state.setTrayOnly(false);
                          }
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        icon: Icons.inventory_2_outlined,
                        iconColor: state.archiveOnly
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface.withValues(alpha: 0.65),
                        label:
                            '${strings.t("Archive", "الأرشيف")} (${state.archivedPerfumes.length})',
                        selected: state.archiveOnly,
                        onTap: () => state.setArchiveOnly(!state.archiveOnly),
                      ),
                      const SizedBox(width: 8),
                      ...state.categories.map((cat) {
                        final selected = state.selectedCategoryId == cat.id;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: _FilterPill(
                            label: cat.label(state.isArabic),
                            selected: selected,
                            onTap: () {
                              state.setCategoryFilter(selected ? null : cat.id);
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // Monthly Rotation Tray Shelf Banner
                if (showTrayBanner) ...[
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        strings.t('✨ Monthly Perfume Tray', '✨ صينية عطور الشهر'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      TextButton(
                        onPressed: () => showShareShelfCard(context),
                        child: Text(strings.t('Share Tray', 'مشاركة الصينية')),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 112,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: trayList.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (ctx, i) {
                        final p = trayList[i];
                        return InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PerfumeDetailScreen(perfumeId: p.id),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 164,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.colorScheme.primary.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                PerfumeBottleArt(
                                  perfume: p,
                                  width: 48,
                                  height: 70,
                                  borderRadius: 10,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelMedium?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        ScentTranslator.accord(
                                          p.primaryAccord,
                                          state.isArabic,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Empty States
        if (state.perfumes.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      size: 56,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      strings.emptyWardrobeTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      strings.emptyWardrobeSub,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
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
                    ),
                  ],
                ),
              ),
            ),
          )
        else if (filtered.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    state.archiveOnly
                        ? Icons.inventory_2_outlined
                        : Icons.search_off_rounded,
                    size: 48,
                    color: theme.colorScheme.primary.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.archiveOnly
                        ? strings.t(
                            'No finished or archived bottles yet',
                            'مفيش عطور في الأرشيف حالياً',
                          )
                        : strings.noSearchResults,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      _searchController.clear();
                      state.clearFilters();
                    },
                    child: Text(strings.clearFilters),
                  ),
                ],
              ),
            ),
          )
        else if (state.isShelfView && !state.wishlistOnly && !state.archiveOnly)
          // FREEFORM DRAG & DROP CLOSET MAP (Unlimited bottles per shelf + 2D Neighbor GPS!)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 96),
              child: FreeformClosetView(
                externalSearchQuery: state.searchQuery,
                activeFilterIds: (state.selectedCategoryId != null ||
                        state.favoritesOnly ||
                        state.trayOnly ||
                        state.selectedNoteFilter != null)
                    ? filtered.map((p) => p.id).toSet()
                    : null,
                onDragActiveChanged: (active) {
                  if (_isClosetDragging != active) {
                    setState(() => _isClosetDragging = active);
                  }
                },
              ),
            ),
          )
        else if (state.isShelfView)
          // BOUTIQUE SHELF VIEW (Wishlist / Archive shelf ledges)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, rowIdx) {
                  final start = rowIdx * 3;
                  final end = (start + 3).clamp(0, filtered.length);
                  final rowBottles = filtered.sublist(start, end);
                  return _BoutiqueShelfRow(
                    bottles: rowBottles,
                    isArabic: state.isArabic,
                    onTap: (p) => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PerfumeDetailScreen(perfumeId: p.id),
                      ),
                    ),
                  );
                },
                childCount: (filtered.length / 3).ceil(),
              ),
            ),
          )
        else
          // CLASSIC LUXURY CARD GRID VIEW
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.62,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final perfume = filtered[index];
                  return PerfumeCard(
                    perfume: perfume,
                    categories: state.categories,
                    isArabic: state.isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PerfumeDetailScreen(
                            perfumeId: perfume.id,
                          ),
                        ),
                      );
                    },
                    onToggleFavorite: () => state.toggleFavorite(perfume.id),
                  );
                },
                childCount: filtered.length,
              ),
            ),
          ),
      ],
    );
  }
}

class _BoutiqueShelfRow extends StatelessWidget {
  final List<Perfume> bottles;
  final bool isArabic;
  final ValueChanged<Perfume> onTap;

  const _BoutiqueShelfRow({
    required this.bottles,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(3, (i) {
                if (i >= bottles.length) {
                  return const Expanded(child: SizedBox());
                }
                final p = bottles[i];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onTap(p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            alignment: Alignment.topRight,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: isDark ? 0.35 : 0.12,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: PerfumeBottleArt(
                                  perfume: p,
                                  width: 84,
                                  height: 112,
                                  borderRadius: 14,
                                ),
                              ),
                              if (p.isArchived && p.wouldRepurchase != null)
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    p.wouldRepurchase! ? '✅' : '❌',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 11.5,
                            ),
                          ),
                          Text(
                            p.brand,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 9.5,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 6),
          // Luxury Warm Walnut / Marble Boutique Shelf Ledge
          Container(
            height: 14,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? const [Color(0xFF43362C), Color(0xFF2B211A)]
                    : const [Color(0xFFE7D3B5), Color(0xFFC4A273)],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.16),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolShortcutChip extends StatelessWidget {
  final String emoji;
  final IconData icon;
  final bool useEmoji;
  final String label;
  final VoidCallback onTap;

  const _ToolShortcutChip({
    required this.emoji,
    required this.icon,
    required this.useEmoji,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (useEmoji)
                Text(emoji, style: const TextStyle(fontSize: 13.5))
              else
                Icon(icon, size: 15, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    this.icon,
    this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = selected
        ? theme.colorScheme.primary.withValues(alpha: 0.2)
        : theme.colorScheme.surfaceContainerHighest;
    final borderColor = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;
    final textColor = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: borderColor, width: selected ? 1.3 : 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: iconColor ?? textColor),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: textColor,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
