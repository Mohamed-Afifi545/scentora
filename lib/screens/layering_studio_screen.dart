import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/perfume_bottle_art.dart';
import '../widgets/save_combo_dialog.dart';
import '../widgets/share_combo_card.dart';
import 'closet_map_screen.dart';
import 'perfume_detail_screen.dart';

class LayeringStudioScreen extends StatefulWidget {
  const LayeringStudioScreen({super.key});

  @override
  State<LayeringStudioScreen> createState() => _LayeringStudioScreenState();
}

class _LayeringStudioScreenState extends State<LayeringStudioScreen> {
  String? _occasionFilterId;
  bool _topFiveOnly = true;

  Future<void> _showTripleRoutineBuilder(BuildContext context, AppState state) async {
    final owned = state.ownedPerfumes;
    if (owned.length < 2) return;
    final strings = state.strings;

    final baseCandidates = owned
        .where((p) => p.productType == 'Body Lotion' || p.productType == 'Perfume Oil')
        .toList();
    Perfume step1 = baseCandidates.isNotEmpty ? baseCandidates.first : owned[0];
    Perfume step2 = owned.firstWhere((p) => p.id != step1.id, orElse: () => owned[0]);
    Perfume? step3 = owned.length >= 3
        ? owned.firstWhere((p) => p.id != step1.id && p.id != step2.id, orElse: () => owned[0])
        : null;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.t('3-Step Layering Routine', 'روتين لايرنج من 3 خطوات'),
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                strings.t(
                  'Combine Body Lotion/Oil + Core Perfume + Top Mist/Perfume & share your card!',
                  'اجمعي لوشن أو زيت + برفيوم أساسي + ميست أو برفيوم خفيف وشاركي الكارت!',
                ),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<Perfume>(
                initialValue: step1,
                decoration: InputDecoration(
                  labelText: strings.t('1st — Skin Base (Lotion / Oil / Heavy)', '١. القاعدة (لوشن / زيت / عطر تقيل)'),
                ),
                items: owned
                    .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(
                            '${p.name} (${ScentTranslator.productType(p.productType, state.isArabic)})',
                          ),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => step1 = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<Perfume>(
                initialValue: step2,
                decoration: InputDecoration(
                  labelText: strings.t('2nd — Core Perfume', '٢. البرفيوم الأساسي'),
                ),
                items: owned
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => step2 = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<Perfume?>(
                initialValue: step3,
                decoration: InputDecoration(
                  labelText: strings.t('3rd — Top Veil / Body Mist (optional)', '٣. اللمسة الأخيرة / ميست (اختياري)'),
                ),
                items: [
                  DropdownMenuItem<Perfume?>(
                    value: null,
                    child: Text(strings.t('None (2-Step Combo)', 'بدون (خطوتين بس)')),
                  ),
                  ...owned.map((p) => DropdownMenuItem<Perfume?>(
                        value: p,
                        child: Text(
                          '${p.name} (${ScentTranslator.productType(p.productType, state.isArabic)})',
                        ),
                      )),
                ],
                onChanged: (v) => setModal(() => step3 = v),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        showShareComboCard(
                          context: context,
                          firstSpray: step1,
                          secondSpray: step2,
                          thirdSpray: step3,
                          harmonyTag: strings.t('My Signature Routine', 'روتيني المميز'),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 17),
                      label: Text(strings.t('Share Card', 'مشاركة الكارت')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final ids = [step1.id, step2.id, if (step3 != null) step3!.id];
                        await state.logScentOfTheDay(perfumeIds: ids);
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(strings.t(
                                'Logged routine as Scent of the Day!',
                                'تم تسجيل الروتين كعطر النهاردة!',
                              )),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.check_rounded, size: 17),
                      label: Text(strings.t('Wear Today', 'لبسته النهاردة')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCustomComboPicker(BuildContext context, AppState state) async {
    final owned = state.ownedPerfumes;
    if (owned.length < 2) return;
    Perfume baseP = owned[0];
    Perfume topP = owned[1];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.strings.logCustomCombo,
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<Perfume>(
                initialValue: baseP,
                decoration: InputDecoration(labelText: state.strings.firstSpray),
                items: owned
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => baseP = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<Perfume>(
                initialValue: topP,
                decoration: InputDecoration(labelText: state.strings.secondSpray),
                items: owned
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModal(() => topP = v);
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: baseP.id == topP.id
                      ? null
                      : () {
                          Navigator.pop(ctx);
                          showSaveComboDialog(
                            context: context,
                            basePerfume: baseP,
                            topPerfume: topP,
                          );
                        },
                  child: Text(state.strings.saveCombo),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final topCombos = state.discoverTopCombosForCategory(
      _occasionFilterId,
      limit: _topFiveOnly ? 5 : 20,
    );

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TabBar(
              tabs: [
                Tab(text: strings.discoverTab),
                Tab(text: '${strings.savedTab} (${state.savedCombos.length})'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                // TAB 1: TOP WARDROBE COMBOS + OCCASION FILTER
                if (state.ownedPerfumes.length < 2)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        strings.needMoreForLayering,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                    children: [
                      // Spotlight Banner: Top 5 Combos in Wardrobe
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _topFiveOnly
                                  ? strings.t(
                                      '🏆 Top 5 Combos in Your Wardrobe',
                                      '🏆 أقوى 5 كومبوهات في خزانتك',
                                    )
                                  : strings.t(
                                      '✨ All Smart Combos (${topCombos.length})',
                                      '✨ كل الكومبوهات الذكية (${topCombos.length})',
                                    ),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(() => _topFiveOnly = !_topFiveOnly),
                            child: Text(
                              _topFiveOnly
                                  ? strings.t('Show All', 'عرض الكل')
                                  : strings.t('Top 5', 'أقوى 5'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Occasion Filter Strip
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(strings.allFilter),
                                selected: _occasionFilterId == null,
                                onSelected: (_) =>
                                    setState(() => _occasionFilterId = null),
                              ),
                            ),
                            ...state.categories.map((cat) {
                              final sel = _occasionFilterId == cat.id;
                              return Padding(
                                padding: const EdgeInsetsDirectional.only(end: 8),
                                child: ChoiceChip(
                                  label: Text(cat.label(state.isArabic)),
                                  selected: sel,
                                  onSelected: (_) => setState(
                                    () => _occasionFilterId = sel ? null : cat.id,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (topCombos.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              strings.t(
                                'No combos match this occasion yet — tag more perfumes with this occasion!',
                                'مفيش كومبوهات للمناسبة دي لسه — أضيفي التصنيف ده لعطورك أو اختاري "الكل"!',
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        ...topCombos.asMap().entries.map((entry) {
                          final rank = entry.key + 1;
                          final rec = entry.value;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        _MiniPairVisual(
                                          first: rec.firstSpray,
                                          second: rec.secondSpray,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '#$rank • ${rec.harmonyTag(state.isArabic)}',
                                                style: theme.textTheme.labelSmall
                                                    ?.copyWith(
                                                  color: AppColors.roseBronze,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${rec.firstSpray.name} + ${rec.secondSpray.name}',
                                                style: theme.textTheme.titleMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                rec.bestOccasion(state.isArabic),
                                                style: theme.textTheme.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary
                                                .withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Text(
                                            '${rec.compatibilityScore}%',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              color: theme.colorScheme.primary,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      rec.reason(state.isArabic),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.85),
                                        height: 1.4,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '1️⃣ ${rec.firstSpray.name}  →  2️⃣ ${rec.secondSpray.name}',
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        IconButton(
                                          tooltip: strings.t(
                                            'Locate Both in Closet',
                                            'أماكن الإزازتين في الدولاب',
                                          ),
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => ClosetMapScreen(
                                                initialHighlightIds: [
                                                  rec.firstSpray.id,
                                                  rec.secondSpray.id,
                                                ],
                                                initialHighlightRoles: [
                                                  strings.t(
                                                    '1️⃣ Base',
                                                    '1️⃣ الأولى',
                                                  ),
                                                  strings.t(
                                                    '2️⃣ Top',
                                                    '2️⃣ الثانية',
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.my_location_rounded,
                                            size: 19,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: strings.t(
                                            'Wear Combo Today',
                                            'سجّلي الكومبو لليوم',
                                          ),
                                          onPressed: () async {
                                            await state.logScentOfTheDay(
                                              perfumeIds: [
                                                rec.firstSpray.id,
                                                rec.secondSpray.id,
                                              ],
                                            );
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(strings.t(
                                                    'Combo logged for today!',
                                                    'تم تسجيل الكومبو لعطر النهاردة!',
                                                  )),
                                                ),
                                              );
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.check_circle_outline_rounded,
                                            size: 19,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: strings.t(
                                            'Share Combo Card',
                                            'مشاركة كارت الكومبو',
                                          ),
                                          onPressed: () => showShareComboCard(
                                            context: context,
                                            firstSpray: rec.firstSpray,
                                            secondSpray: rec.secondSpray,
                                            compatibilityScore:
                                                rec.compatibilityScore,
                                            harmonyTag:
                                                rec.harmonyTag(state.isArabic),
                                            occasion:
                                                rec.bestOccasion(state.isArabic),
                                          ),
                                          icon: const Icon(
                                            Icons.share_outlined,
                                            size: 19,
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed: () => showSaveComboDialog(
                                            context: context,
                                            basePerfume: rec.firstSpray,
                                            topPerfume: rec.secondSpray,
                                            defaultOccasion:
                                                rec.bestOccasion(state.isArabic),
                                          ),
                                          icon: const Icon(
                                            Icons.bookmark_add_outlined,
                                            size: 18,
                                          ),
                                          label: Text(strings.saveCombo),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),

                // TAB 2: Saved & Rated Combos
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
                  children: [
                    if (state.ownedPerfumes.length >= 2)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _showCustomComboPicker(context, state),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: Text(strings.logCustomCombo),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () =>
                                    _showTripleRoutineBuilder(context, state),
                                icon: const Icon(Icons.layers_rounded, size: 18),
                                label: Text(strings.t('3-Step Routine', 'روتين 3 خطوات')),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (state.savedCombos.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48),
                        child: Column(
                          children: [
                            Icon(
                              Icons.bookmarks_outlined,
                              size: 48,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              strings.noSavedCombos,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              strings.noSavedCombosSub,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    else
                      ...state.savedCombos.map((combo) {
                        final baseP = state.getPerfumeById(combo.basePerfumeId);
                        final topP = state.getPerfumeById(combo.topPerfumeId);
                        if (baseP == null || topP == null) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      _MiniPairVisual(first: baseP, second: topP),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            GestureDetector(
                                              onTap: () => Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      PerfumeDetailScreen(
                                                    perfumeId: baseP.id,
                                                  ),
                                                ),
                                              ),
                                              child: Text(
                                                '1️⃣ ${baseP.name}',
                                                style: theme.textTheme.titleSmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () => Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      PerfumeDetailScreen(
                                                    perfumeId: topP.id,
                                                  ),
                                                ),
                                              ),
                                              child: Text(
                                                '2️⃣ ${topP.name}',
                                                style: theme.textTheme.titleSmall
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: List.generate(5, (i) {
                                                return Icon(
                                                  i < combo.rating
                                                      ? Icons.star_rounded
                                                      : Icons
                                                          .star_outline_rounded,
                                                  size: 16,
                                                  color: AppColors.gold,
                                                );
                                              }),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: strings.t('Share Card', 'مشاركة الكارت'),
                                        onPressed: () => showShareComboCard(
                                          context: context,
                                          firstSpray: baseP,
                                          secondSpray: topP,
                                          occasion: combo.occasion,
                                        ),
                                        icon: const Icon(
                                          Icons.share_outlined,
                                          size: 20,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            state.deleteSavedCombo(combo.id),
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (combo.occasion.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      '✨ ${combo.occasion}',
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                  if (combo.userNote.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      combo.userNote,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniPairVisual extends StatelessWidget {
  final Perfume first;
  final Perfume second;

  const _MiniPairVisual({required this.first, required this.second});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 62,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            child: PerfumeBottleArt(
              perfume: first,
              width: 40,
              height: 54,
              borderRadius: 10,
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: 0,
            child: PerfumeBottleArt(
              perfume: second,
              width: 40,
              height: 54,
              borderRadius: 10,
            ),
          ),
        ],
      ),
    );
  }
}
