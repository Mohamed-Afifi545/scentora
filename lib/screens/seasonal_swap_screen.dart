import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/perfume_bottle_art.dart';
import 'closet_map_screen.dart';

/// #2 Seasonal Closet Swap Planner:
/// Inspects every bottle placed on the user's Freeform Closet Map and tells you
/// which seasonal stars are hiding in the back (move to front edge!) and which
/// off-season bottles are hogging front-row space (tuck to the back!).
class SeasonalSwapScreen extends StatefulWidget {
  const SeasonalSwapScreen({super.key});

  @override
  State<SeasonalSwapScreen> createState() => _SeasonalSwapScreenState();
}

class _SeasonalSwapScreenState extends State<SeasonalSwapScreen> {
  late String _seasonKey;

  @override
  void initState() {
    super.initState();
    _seasonKey = AppState.currentCalendarSeasonKey();
  }

  String _seasonLabel(String key, bool isArabic) {
    switch (key) {
      case 'winter':
        return isArabic ? '❄️ الشتاء' : '❄️ Winter';
      case 'spring':
        return isArabic ? '🌸 الربيع' : '🌸 Spring';
      case 'summer':
        return isArabic ? '☀️ الصيف' : '☀️ Summer';
      case 'fall':
      default:
        return isArabic ? '🍂 الخريف' : '🍂 Fall';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.strings;
    final theme = Theme.of(context);

    final totalPlaced = state.closetShelves
        .fold<int>(0, (sum, sh) => sum + sh.placements.length);
    final plan = state.analyzeSeasonalSwap(_seasonKey);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('Seasonal Closet Swap', 'مساعد التبديل الموسمي')),
        actions: [
          IconButton(
            tooltip: s.t('Open Closet Map', 'افتح خريطة الدولاب'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ClosetMapScreen()),
            ),
            icon: const Icon(Icons.shelves),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          Text(
            s.t(
              'Rotate your closet shelves for the season — bring stars to the front edge and tuck off-season bottles into the back!',
              'رتّب أرفف دولابك مع تغيّر الفصول — طلّع عطور الموسم قدام إيدك ورجّع عطور الموسم التاني للصف الخلفي!',
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),

          // Season Selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'winter',
                  label: Text(_seasonLabel('winter', state.isArabic)),
                ),
                ButtonSegment(
                  value: 'spring',
                  label: Text(_seasonLabel('spring', state.isArabic)),
                ),
                ButtonSegment(
                  value: 'summer',
                  label: Text(_seasonLabel('summer', state.isArabic)),
                ),
                ButtonSegment(
                  value: 'fall',
                  label: Text(_seasonLabel('fall', state.isArabic)),
                ),
              ],
              selected: {_seasonKey},
              onSelectionChanged: (v) => setState(() => _seasonKey = v.first),
            ),
          ),

          const SizedBox(height: 16),

          if (totalPlaced == 0)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const Text('🗄️', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 10),
                    Text(
                      s.t(
                        'Place your perfumes on your Closet Map first',
                        'حط عطورك على خريطة الدولاب الأول',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.t(
                        'Once bottles are arranged on your shelves, Scentora detects which ones are buried in the back for this season.',
                        'أول ما توزّع إزايزك على الأرفف، سينتورا هيكشفلك العطور المناسبة للموسم اللي مستخبية ورا.',
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ClosetMapScreen()),
                      ),
                      icon: const Icon(Icons.shelves, size: 18),
                      label: Text(s.t('Open Closet Map', 'افتح خريطة الدولاب')),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            // Summary + One-Tap Rotate All Banner
            Card(
              color: theme.colorScheme.primary.withValues(alpha: 0.09),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _SwapStatPill(
                            emoji: '⬆️',
                            count: plan.bringToFront.length,
                            label: s.t('Bring Front', 'طلّعهم قدام'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SwapStatPill(
                            emoji: '⬇️',
                            count: plan.moveToBack.length,
                            label: s.t('Move Back', 'رجّعهم ورا'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SwapStatPill(
                            emoji: '✅',
                            count: plan.alreadyWellPlacedCount,
                            label: s.t('All Set', 'في مكانهم'),
                          ),
                        ),
                      ],
                    ),
                    if (plan.totalActions > 0) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () async {
                                final count = await state
                                    .applyAllSeasonalSwaps(_seasonKey);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(s.t(
                                        '🔄 Rotated $count bottle(s) on your Closet Map!',
                                        '🔄 تم تبديل أماكن $count عطر على خريطة الدولاب!',
                                      )),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.auto_fix_high_rounded,
                                  size: 18),
                              label: Text(
                                s.t('Auto-Swap Map', 'تبديل تلقائي للخريطة'),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            onPressed: () {
                              final ids = [
                                ...plan.bringToFront.map((e) => e.perfume.id),
                                ...plan.moveToBack.map((e) => e.perfume.id),
                              ];
                              final roles = [
                                ...plan.bringToFront.map((_) =>
                                    s.t('⬆️ Front', '⬆️ قدام')),
                                ...plan.moveToBack.map(
                                    (_) => s.t('⬇️ Back', '⬇️ ورا')),
                              ];
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ClosetMapScreen(
                                    initialHighlightIds: ids,
                                    initialHighlightRoles: roles,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.my_location_rounded,
                                size: 17),
                            label: Text(s.t('Map', 'الخريطة')),
                          ),
                        ],
                      ),
                    ] else ...[
                      const SizedBox(height: 10),
                      Text(
                        s.t(
                          '✨ Your closet shelves are already perfectly rotated for ${_seasonLabel(_seasonKey, false)}!',
                          '✨ أرفف دولابك متظبطة ومثالية بالفعل لموسم ${_seasonLabel(_seasonKey, true)}!',
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // SECTION 1: BRING TO FRONT
            if (plan.bringToFront.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                s.t(
                  '⬆️ Bring to Front Edge (${plan.bringToFront.length})',
                  '⬆️ عطور الموسم المستخبية ورا — طلّعها قدام إيدك (${plan.bringToFront.length})',
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              ...plan.bringToFront.map((item) => _SwapRowCard(
                    item: item,
                    moveToFront: true,
                    isArabic: state.isArabic,
                    onLocate: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ClosetMapScreen(
                          initialHighlightIds: [item.perfume.id],
                          initialHighlightRoles: [
                            s.t('⬆️ Move Front', '⬆️ طلّعها قدام')
                          ],
                        ),
                      ),
                    ),
                    onMove: () => state.applyClosetSwapMove(
                      perfumeId: item.perfume.id,
                      moveToFront: true,
                    ),
                  )),
            ],

            // SECTION 2: MOVE TO BACK
            if (plan.moveToBack.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                s.t(
                  '⬇️ Tuck into Back Row (${plan.moveToBack.length})',
                  '⬇️ عطور غير موسمية قدام إيدك — رجّعها الصف الخلفي (${plan.moveToBack.length})',
                ),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              ...plan.moveToBack.map((item) => _SwapRowCard(
                    item: item,
                    moveToFront: false,
                    isArabic: state.isArabic,
                    onLocate: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ClosetMapScreen(
                          initialHighlightIds: [item.perfume.id],
                          initialHighlightRoles: [
                            s.t('⬇️ Move Back', '⬇️ رجّعها ورا')
                          ],
                        ),
                      ),
                    ),
                    onMove: () => state.applyClosetSwapMove(
                      perfumeId: item.perfume.id,
                      moveToFront: false,
                    ),
                  )),
            ],
          ],
        ],
      ),
    );
  }
}

class _SwapStatPill extends StatelessWidget {
  final String emoji;
  final int count;
  final String label;

  const _SwapStatPill({
    required this.emoji,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('$emoji $count',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _SwapRowCard extends StatelessWidget {
  final ClosetSwapSuggestion item;
  final bool moveToFront;
  final bool isArabic;
  final VoidCallback onLocate;
  final VoidCallback onMove;

  const _SwapRowCard({
    required this.item,
    required this.moveToFront,
    required this.isArabic,
    required this.onLocate,
    required this.onMove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pct = (item.seasonScore * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              PerfumeBottleArt(
                perfume: item.perfume,
                width: 48,
                height: 64,
                borderRadius: 10,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.perfume.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${item.perfume.brand} • 🗄️ ${item.shelf.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isArabic
                          ? 'ملاءمة الموسم: $pct% • حالياً ${item.placement.y < 0.5 ? "في عمق الرف ورا" : "قدام إيدك"}'
                          : 'Season fit: $pct% • Currently ${item.placement.y < 0.5 ? "in back" : "at front"}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: moveToFront
                            ? theme.colorScheme.primary
                            : theme.textTheme.bodySmall?.color,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isArabic ? 'عرض على الخريطة' : 'Show on Map',
                onPressed: onLocate,
                icon: const Icon(Icons.my_location_rounded, size: 19),
              ),
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 34),
                ),
                onPressed: onMove,
                child: Text(
                  moveToFront
                      ? (isArabic ? '⬆️ قدام' : '⬆️ Front')
                      : (isArabic ? '⬇️ ورا' : '⬇️ Back'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
