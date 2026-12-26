import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/personality_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/perfume_bottle_art.dart';
import '../widgets/share_personality_card.dart';
import '../widgets/share_shelf_card.dart';
import 'notes_and_gaps_screen.dart';
import 'perfume_detail_screen.dart';
import 'seasonal_swap_screen.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime.now();

  Future<void> _showBudgetDialog(BuildContext context, AppState state) async {
    final s = state.strings;
    final ctrl = TextEditingController(
      text: state.yearlyBudget > 0 ? state.yearlyBudget.toStringAsFixed(0) : '',
    );
    String currency = state.budgetCurrency;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(s.t('Perfume Budget', 'ميزانية العطور السنوية')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t(
                  'Set your yearly perfume budget to track spending and get gentle alerts before buying wishlist items.',
                  'حدّد ميزانية العطور السنوية عشان تتابع مصاريفك وتاخد تنبيه هادي قبل شراء عطر جديد.',
                ),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.t('Yearly Limit', 'الحد السنوي'),
                        hintText: '20000',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<String>(
                    value: currency,
                    items: const ['EGP', 'SAR', 'AED', 'USD', 'EUR']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModal(() => currency = v);
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () async {
                final val = double.tryParse(ctrl.text.trim()) ?? 0.0;
                await state.setBudgetConfig(
                  yearlyBudget: val,
                  currency: currency,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLogSotdSheet(
    BuildContext context,
    AppState state, {
    DateTime? targetDate,
  }) async {
    final owned = state.ownedPerfumes;
    if (owned.isEmpty) return;
    final strings = state.strings;
    final selectedIds = <String>{owned.first.id};
    final noteCtrl = TextEditingController();
    int compliments = 0;
    final logDate = targetDate ?? DateTime.now();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 6,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.t(
                    'Log Scent (${logDate.year}-${logDate.month.toString().padLeft(2, "0")}-${logDate.day.toString().padLeft(2, "0")})',
                    'تسجيل العطر (${logDate.year}-${logDate.month.toString().padLeft(2, "0")}-${logDate.day.toString().padLeft(2, "0")})',
                  ),
                  style: Theme.of(ctx).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  strings.t(
                    'Select 1 perfume or multiple scents if you layered:',
                    'اختاري عطر واحد أو أكتر لو عملتي لايرنج:',
                  ),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: owned.map((p) {
                    final sel = selectedIds.contains(p.id);
                    return FilterChip(
                      label: Text(p.name),
                      selected: sel,
                      onSelected: (v) => setModal(() {
                        if (v) {
                          selectedIds.add(p.id);
                        } else if (selectedIds.length > 1) {
                          selectedIds.remove(p.id);
                        }
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.t('👏 Compliments Received', '👏 عدد الإطراءات'),
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Row(
                      children: [
                        IconButton.outlined(
                          visualDensity: VisualDensity.compact,
                          onPressed: compliments > 0
                              ? () => setModal(() => compliments--)
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 16),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '$compliments',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setModal(() => compliments++),
                          icon: const Icon(Icons.add_rounded, size: 16),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: strings.t(
                      'Memory / Mood / Notes (optional)',
                      'ذكرى / ملاحظة عن اليوم (اختياري)',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await state.logScentOfTheDay(
                        perfumeIds: selectedIds.toList(),
                        note: noteCtrl.text,
                        date: logDate,
                        compliments: compliments,
                      );
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(strings.t(
                              'Logged to your Scent Calendar!',
                              'تم التسجيل في تقويم عطورك!',
                            )),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_rounded),
                    label: Text(strings.save),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _monthTitle(DateTime d, bool isArabic) {
    const en = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const ar = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    return '${isArabic ? ar[d.month - 1] : en[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final owned = state.ownedPerfumes;

    // 1. Accord DNA
    final accordCounts = <String, int>{};
    for (final p in owned) {
      for (final a in p.accords.take(3)) {
        accordCounts[a.name] = (accordCounts[a.name] ?? 0) + 1;
      }
    }
    final topAccords = accordCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalAccordHits =
        topAccords.fold<int>(0, (sum, e) => sum + e.value).clamp(1, 99999);

    // 2. Season Averages
    double avgSpring = 0, avgSummer = 0, avgFall = 0, avgWinter = 0;
    if (owned.isNotEmpty) {
      for (final p in owned) {
        avgSpring += p.seasons.spring;
        avgSummer += p.seasons.summer;
        avgFall += p.seasons.fall;
        avgWinter += p.seasons.winter;
      }
      avgSpring /= owned.length;
      avgSummer /= owned.length;
      avgFall /= owned.length;
      avgWinter /= owned.length;
    }

    // 3. Forgotten Gems
    final forgotten = state.forgottenPerfumes.take(5).toList();

    // 4. Most Worn & Compliment Magnet & Collection Value
    Perfume? mostWorn;
    int maxWears = 0;
    for (final p in owned) {
      final c = state.wearCountFor(p.id);
      if (c > maxWears) {
        maxWears = c;
        mostWorn = p;
      }
    }
    final magnet = state.complimentMagnet;
    final personality = PersonalityEngine.analyze(owned);
    final valMap = state.collectionValueByCurrency;
    final valueSummary = valMap.isEmpty
        ? null
        : valMap.entries
            .map((e) => '${e.value.toStringAsFixed(0)} ${e.key}')
            .join(' + ');

    // Calendar helpers
    final daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final firstWeekdayOffset =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday % 7;
    final selectedDayLogs = state.sotdLogsForDay(_selectedDay);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.t('Wardrobe DNA & Calendar', 'بصمة خزانتك والتقويم')),
          actions: [
            IconButton(
              tooltip: state.hidePrices
                  ? strings.t('Show Prices', 'إظهار الأسعار')
                  : strings.t('Hide Prices', 'إخفاء الأسعار'),
              onPressed: state.toggleHidePrices,
              icon: Icon(
                state.hidePrices
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
              ),
            ),
            IconButton(
              tooltip: strings.t('Share My Shelf', 'مشاركة صورة الرف'),
              onPressed: () => showShareShelfCard(context),
              icon: const Icon(Icons.share_outlined),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: strings.t('Wardrobe DNA', 'بصمة خزانتك')),
              Tab(
                text:
                    '${strings.t("SOTD Calendar", "تقويم العطور")} (${state.sotdLogs.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: WARDROBE DNA, VALUE, COMPLIMENTS & FORGOTTEN GEMS
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        value: '${owned.length}',
                        label: strings.t('Owned', 'عطورك'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        value: '${state.sotdLogs.length}',
                        label: strings.t('Wears', 'اللبس'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StatTile(
                        value: '${state.totalCompliments}',
                        label: strings.t('👏 Compl.', '👏 إطراءات'),
                      ),
                    ),
                  ],
                ),

                // Scent Personality Archetype Card
                if (personality != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: Color(personality.accentHex).withValues(alpha: 0.11),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                personality.emoji,
                                style: const TextStyle(fontSize: 32),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      strings.t(
                                        '✨ YOUR SCENT PERSONALITY',
                                        '✨ شخصيتك العطرية',
                                      ),
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: Color(personality.accentHex),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      personality.title(state.isArabic),
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      personality.tagline(state.isArabic),
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: strings.t('Share Story', 'مشاركة الكارت'),
                                onPressed: () => showSharePersonalityCard(
                                  context,
                                  personality,
                                ),
                                icon: const Icon(Icons.share_rounded, size: 20),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            personality.desc(state.isArabic),
                            style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  '${strings.t("Signature", "النوتة")}: ${personality.topNote(state.isArabic)}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              Chip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  '${strings.t("Fav House", "الدار")}: ${personality.favoriteBrand}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                // Collection Value + Total Volume Card
                if (valueSummary != null || state.totalBottleMl > 0) ...[
                  const SizedBox(height: 10),
                  Card(
                    color: theme.colorScheme.primary.withValues(alpha: 0.08),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.t('💰 Collection Value', '💰 قيمة مجموعتك'),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                state.hidePrices
                                    ? '••••••'
                                    : (valueSummary ?? '—'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          if (state.totalBottleMl > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${state.totalBottleMl} ${strings.t("ml total", "مل إجمالي")}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],

                // #5 Perfume Budget Tracker & Wishlist Redundancy Watch
                const SizedBox(height: 10),
                Builder(builder: (ctx) {
                  final budget = state.yearlyBudget;
                  final spentYear = state.spentThisYearInBudgetCurrency;
                  final spentMonth = state.spentThisMonthInBudgetCurrency;
                  final wishlistCost = state.wishlistTotalInBudgetCurrency;
                  final ratio = budget > 0 ? (spentYear / budget) : 0.0;
                  final barColor = ratio >= 1.0
                      ? Colors.red.shade600
                      : ratio >= 0.78
                          ? Colors.orange.shade700
                          : theme.colorScheme.primary;
                  final mask = state.hidePrices;
                  String fmt(double v) =>
                      mask ? '••••' : '${v.toStringAsFixed(0)} ${state.budgetCurrency}';

                  final riskyWishlist = state.wishlistPerfumes
                      .map((w) => (w, state.analyzeRedundancy(w)))
                      .where((e) => e.$2.maxOverlapPercent >= 65)
                      .toList();

                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                strings.t(
                                  '🛡️ Budget & Buy Guard',
                                  '🛡️ الميزانية ومانع التكرار',
                                ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _showBudgetDialog(context, state),
                                icon: const Icon(Icons.edit_outlined, size: 15),
                                label: Text(
                                  budget > 0
                                      ? strings.t('Edit', 'تعديل')
                                      : strings.t('Set Budget', 'ضبط الميزانية'),
                                ),
                              ),
                            ],
                          ),
                          if (budget <= 0)
                            Text(
                              strings.t(
                                'Set a yearly perfume budget to track spending & check wishlist affordability.',
                                'حدّد ميزانية سنوية للعطور عشان تتابع مصاريفك وتعرف لو عطر الـ Wishlist مناسب لميزانيتك.',
                              ),
                              style: theme.textTheme.bodySmall,
                            )
                          else ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${strings.t("Spent this year", "المصروف السنة دي")}: ${fmt(spentYear)}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${(ratio * 100).round()}%',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: barColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                minHeight: 8,
                                color: barColor,
                                backgroundColor: barColor.withValues(alpha: 0.16),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    '${strings.t("Budget", "الميزانية")}: ${fmt(budget)}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                                Chip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    '${strings.t("This Month", "الشهر ده")}: ${fmt(spentMonth)}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                                if (wishlistCost > 0)
                                  Chip(
                                    visualDensity: VisualDensity.compact,
                                    label: Text(
                                      '🛍️ Wishlist: ${fmt(wishlistCost)}',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                          if (riskyWishlist.isNotEmpty) ...[
                            const Divider(height: 18),
                            Text(
                              strings.t(
                                '⚠️ High-Overlap Wishlist Alerts',
                                '⚠️ تنبيهات تكرار في قائمة الأمنيات',
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.orange.shade800,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...riskyWishlist.map((item) {
                              final w = item.$1;
                              final rep = item.$2;
                              final topMatch = rep.matches.isNotEmpty
                                  ? rep.matches.first.perfume.name
                                  : '';
                              return ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  w.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  strings.t(
                                    '${rep.maxOverlapPercent}% similar to $topMatch',
                                    'تشابه ${rep.maxOverlapPercent}% مع $topMatch',
                                  ),
                                  style: theme.textTheme.bodySmall,
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                ),
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        PerfumeDetailScreen(perfumeId: w.id),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  );
                }),

                // Quick Shortcut to Wardrobe Gaps + Seasonal Swap + Share Shelf
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotesAndGapsScreen(initialTab: 1),
                          ),
                        ),
                        icon: const Icon(Icons.auto_fix_high_outlined, size: 17),
                        label: Text(
                          strings.t('Gaps', 'الفجوات'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SeasonalSwapScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.swap_vert_circle_outlined,
                            size: 17),
                        label: Text(
                          strings.t('Swap', 'تبديل موسمي'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showShareShelfCard(context),
                        icon: const Icon(Icons.collections_outlined, size: 17),
                        label: Text(
                          strings.t('Shelf', 'صورة الرف'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),

                if (magnet != null) ...[
                  const SizedBox(height: 14),
                  Card(
                    color: const Color(0xFFC95A74).withValues(alpha: 0.1),
                    child: ListTile(
                      leading: PerfumeBottleArt(
                        perfume: magnet,
                        width: 44,
                        height: 56,
                        borderRadius: 10,
                      ),
                      title: Text(
                        strings.t('🏆 Compliment Magnet', '🏆 أكتر عطر جابلك إطراءات'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: const Color(0xFFC95A74),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${magnet.name} (${magnet.brand}) • 👏 ${magnet.complimentsCount}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PerfumeDetailScreen(perfumeId: magnet.id),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                if (owned.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        strings.t(
                          'Add perfumes to your wardrobe to unlock your personal Scent DNA!',
                          'ضيفي عطورك في الخزانة عشان تظهرلك بصمتك العطرية وإحصائياتك!',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else ...[
                  Text(
                    strings.t('Your Signature Accord DNA', 'بصمة الأكوردز المفضلة عندك'),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: topAccords.take(6).map((e) {
                          final pct = (e.value / totalAccordHits).clamp(0.05, 1.0);
                          final color = AppColors.accordColor(e.key);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      ScentTranslator.accord(e.key, state.isArabic),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text('${(pct * 100).round()}%'),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 8,
                                    backgroundColor: color.withValues(alpha: 0.16),
                                    valueColor: AlwaysStoppedAnimation(color),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  Text(
                    strings.t('Season Balance', 'توازن المواسم في مجموعتك'),
                    style: theme.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _MiniBar(strings.spring, avgSpring, const Color(0xFF7EA874)),
                          const SizedBox(height: 8),
                          _MiniBar(strings.summer, avgSummer, const Color(0xFFE5A93C)),
                          const SizedBox(height: 8),
                          _MiniBar(strings.fall, avgFall, const Color(0xFFC9733B)),
                          const SizedBox(height: 8),
                          _MiniBar(strings.winter, avgWinter, const Color(0xFF6B8EB8)),
                        ],
                      ),
                    ),
                  ),

                  if (forgotten.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      strings.t('💎 Forgotten Gems (Need Some Love)', '💎 عطور منسية في الخزانة'),
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    ...forgotten.map((p) {
                      final last = state.lastWornFor(p.id);
                      final sub = last == null
                          ? strings.t('Never logged yet', 'لسه متسجلتش ولا مرة')
                          : strings.t(
                              'Last worn ${DateTime.now().difference(last).inDays}d ago',
                              'آخر مرة من ${DateTime.now().difference(last).inDays} يوم',
                            );
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: PerfumeBottleArt(
                            perfume: p,
                            width: 40,
                            height: 50,
                            borderRadius: 8,
                          ),
                          title: Text(
                            p.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text('${p.brand} • $sub'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: strings.t('Add to Monthly Tray', 'ضعي في الصينية'),
                                onPressed: () => state.toggleMonthlyTray(p.id),
                                icon: Icon(
                                  p.inMonthlyTray
                                      ? Icons.auto_awesome_rounded
                                      : Icons.auto_awesome_outlined,
                                  color: p.inMonthlyTray
                                      ? theme.colorScheme.primary
                                      : null,
                                  size: 20,
                                ),
                              ),
                              FilledButton.tonal(
                                onPressed: () async {
                                  await state.logScentOfTheDay(perfumeIds: [p.id]);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(strings.t(
                                          'Logged ${p.name} for today!',
                                          'تم تسجيل ${p.name} لعطر النهاردة!',
                                        )),
                                      ),
                                    );
                                  }
                                },
                                child: Text(strings.t('Wear', 'لبسته')),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PerfumeDetailScreen(perfumeId: p.id),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ],
            ),

            // TAB 2: INTERACTIVE SOTD MONTHLY CALENDAR & MEMORY LOG
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
              children: [
                // Interactive Monthly Calendar Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: () => setState(() {
                                _focusedMonth = DateTime(
                                  _focusedMonth.year,
                                  _focusedMonth.month - 1,
                                );
                              }),
                              icon: const Icon(Icons.chevron_left_rounded),
                            ),
                            Text(
                              _monthTitle(_focusedMonth, state.isArabic),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() {
                                _focusedMonth = DateTime(
                                  _focusedMonth.year,
                                  _focusedMonth.month + 1,
                                );
                              }),
                              icon: const Icon(Icons.chevron_right_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: (state.isArabic
                                  ? const ['أح', 'إث', 'ثل', 'أر', 'خم', 'جم', 'سب']
                                  : const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                              .map((d) => SizedBox(
                                    width: 34,
                                    child: Text(
                                      d,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 6),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: firstWeekdayOffset + daysInMonth,
                          itemBuilder: (_, idx) {
                            if (idx < firstWeekdayOffset) {
                              return const SizedBox.shrink();
                            }
                            final dayNum = idx - firstWeekdayOffset + 1;
                            final dayDate = DateTime(
                              _focusedMonth.year,
                              _focusedMonth.month,
                              dayNum,
                            );
                            final logs = state.sotdLogsForDay(dayDate);
                            final isSelected = _selectedDay.year == dayDate.year &&
                                _selectedDay.month == dayDate.month &&
                                _selectedDay.day == dayDate.day;
                            final isToday = DateTime.now().year == dayDate.year &&
                                DateTime.now().month == dayDate.month &&
                                DateTime.now().day == dayDate.day;

                            return InkWell(
                              onTap: () => setState(() => _selectedDay = dayDate),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? theme.colorScheme.primary
                                      : isToday
                                          ? theme.colorScheme.primary
                                              .withValues(alpha: 0.14)
                                          : null,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$dayNum',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isSelected || isToday
                                            ? FontWeight.w800
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? theme.colorScheme.onPrimary
                                            : null,
                                      ),
                                    ),
                                    if (logs.isNotEmpty)
                                      Container(
                                        margin: const EdgeInsets.only(top: 2),
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? theme.colorScheme.onPrimary
                                              : AppColors.roseBronze,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Log Button for Selected Calendar Day
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: owned.isEmpty
                        ? null
                        : () => _showLogSotdSheet(
                              context,
                              state,
                              targetDate: _selectedDay,
                            ),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: Text(
                      strings.t(
                        'Log Scent for ${_selectedDay.month}/${_selectedDay.day}',
                        'سجّلي عطر ليوم ${_selectedDay.day}/${_selectedDay.month}',
                      ),
                    ),
                  ),
                ),

                if (selectedDayLogs.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    strings.t(
                      'Worn on ${_selectedDay.year}-${_selectedDay.month.toString().padLeft(2, "0")}-${_selectedDay.day.toString().padLeft(2, "0")}',
                      'عطور يوم ${_selectedDay.day}/${_selectedDay.month}/${_selectedDay.year}',
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...selectedDayLogs.map((entry) => _SotdEntryCard(
                        entry: entry,
                        state: state,
                      )),
                ],

                if (mostWorn != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    child: ListTile(
                      leading: PerfumeBottleArt(
                        perfume: mostWorn,
                        width: 44,
                        height: 56,
                        borderRadius: 10,
                      ),
                      title: Text(
                        strings.t('Most Worn Signature', 'أكتر عطر بتلبسيه'),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${mostWorn.name} (${mostWorn.brand}) • $maxWears ${strings.t("wears", "مرة")}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  strings.t('All Recent Logs', 'كل السجل الأخير'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (state.sotdLogs.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        strings.t(
                          'No wears logged yet. Tap any day on the calendar to log your Scent of the Day!',
                          'لسه مسجلتيش عطر اليوم — اختاري أي يوم من التقويم وسجّلي عطرك وذكرياته!',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...state.sotdLogs.map(
                    (entry) => _SotdEntryCard(entry: entry, state: state),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SotdEntryCard extends StatelessWidget {
  final ScentOfTheDayEntry entry;
  final AppState state;

  const _SotdEntryCard({required this.entry, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = entry.perfumeIds
        .map((id) => state.getPerfumeById(id)?.name)
        .whereType<String>()
        .toList();
    if (names.isEmpty) return const SizedBox.shrink();
    final dateStr =
        '${entry.date.year}-${entry.date.month.toString().padLeft(2, '0')}-${entry.date.day.toString().padLeft(2, '0')}';
    final subParts = <String>[
      dateStr,
      if (entry.compliments > 0) '👏 ${entry.compliments}',
      if (entry.note.isNotEmpty) entry.note,
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
          child: Text(names.length > 1 ? '✨' : '🧴'),
        ),
        title: Text(
          names.join(' + '),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(subParts.join(' • ')),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded, size: 19),
          onPressed: () => state.deleteSotdEntry(entry.id),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniBar extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _MiniBar(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 72, child: Text(label, style: const TextStyle(fontSize: 12.5))),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value.clamp(0.05, 1.0),
              minHeight: 7,
              backgroundColor: color.withValues(alpha: 0.16),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 38,
          child: Text(
            '${(value * 100).round()}%',
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
