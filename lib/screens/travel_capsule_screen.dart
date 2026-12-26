import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/layering_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/perfume_bottle_art.dart';
import 'perfume_detail_screen.dart';

class TravelCapsuleScreen extends StatefulWidget {
  const TravelCapsuleScreen({super.key});

  @override
  State<TravelCapsuleScreen> createState() => _TravelCapsuleScreenState();
}

class _TravelCapsuleScreenState extends State<TravelCapsuleScreen> {
  int _days = 5;
  String _weather = 'mild'; // warm | mild | cool
  int _maxBottles = 3;
  final Set<String> _selectedCatIds = {'cat_daily', 'cat_evening'};

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final owned = state.ownedPerfumes;

    final capsule = state.buildTravelCapsule(
      days: _days,
      weather: _weather,
      categoryIds: _selectedCatIds.toList(),
      maxBottles: _maxBottles,
    );

    // Every possible layering combo from ONLY the packed bottles!
    final travelCombos = capsule.length >= 2
        ? LayeringEngine.discoverTopPairs(capsule, limit: 6)
        : <LayeringRecommendation>[];

    // Estimated atomizer ml needed (~5 sprays/day, ~10 sprays per ml)
    final estimatedMl = ((_days * 5) / 10).ceil().clamp(2, 30);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('Travel Capsule Picker', 'حقيبة السفر الذكية')),
      ),
      body: owned.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text(
                  strings.t(
                    'Add perfumes to your wardrobe first to build a smart travel packing list!',
                    'ضيفي عطورك في الخزانة الأول عشان نجهزلك حقيبة السفر!',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              strings.t('Trip Length', 'مدة السفر'),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              strings.t('$_days days', '$_days أيام'),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _days.toDouble(),
                          min: 2,
                          max: 14,
                          divisions: 12,
                          onChanged: (v) => setState(() => _days = v.round()),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          strings.t('Destination Weather', 'جو السفر'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: [
                            ButtonSegment(
                              value: 'warm',
                              label: Text(strings.weatherWarm),
                            ),
                            ButtonSegment(
                              value: 'mild',
                              label: Text(strings.weatherMild),
                            ),
                            ButtonSegment(
                              value: 'cool',
                              label: Text(strings.weatherCool),
                            ),
                          ],
                          selected: {_weather},
                          onSelectionChanged: (v) =>
                              setState(() => _weather = v.first),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          strings.t('Max Bottles to Pack', 'أقصى عدد إزايز في الشنطة'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<int>(
                          segments: [
                            ButtonSegment(
                              value: 2,
                              label: Text(strings.t('2 Bottles', 'عطرين')),
                            ),
                            ButtonSegment(
                              value: 3,
                              label: Text(strings.t('3 Bottles', '3 عطور')),
                            ),
                          ],
                          selected: {_maxBottles},
                          onSelectionChanged: (v) =>
                              setState(() => _maxBottles = v.first),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          strings.t('Planned Occasions', 'مناسبات الرحلة'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: state.categories.map((cat) {
                            final sel = _selectedCatIds.contains(cat.id);
                            return FilterChip(
                              label: Text(cat.label(state.isArabic)),
                              selected: sel,
                              onSelected: (v) => setState(() {
                                if (v) {
                                  _selectedCatIds.add(cat.id);
                                } else {
                                  _selectedCatIds.remove(cat.id);
                                }
                              }),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Recommended Packing List
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      strings.t('🧳 Pack These ${capsule.length} Bottles', '🧳 خدي معاكي الـ ${capsule.length} عطور دول'),
                      style: theme.textTheme.titleLarge,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        strings.t('~$estimatedMl ml total', 'حوالي $estimatedMl مل'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...capsule.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final p = entry.value;
                  final role = p.nightScore > p.dayScore + 0.15
                      ? strings.t('Evening & Date Anchor', 'للسهرة والخروجات المسائية')
                      : p.dayScore > p.nightScore + 0.15
                          ? strings.t('Daytime & Exploring', 'للنهار والمشاوير الصباحية')
                          : strings.t('All-Rounder Day to Night', 'شامل ينفع نهار وليل');

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: PerfumeBottleArt(
                        perfume: p,
                        width: 44,
                        height: 58,
                        borderRadius: 10,
                      ),
                      title: Text(
                        '${idx + 1}. ${p.name}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        '${p.brand} • ${ScentTranslator.accord(p.primaryAccord, state.isArabic)}\n✨ $role',
                      ),
                      isThreeLine: true,
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PerfumeDetailScreen(perfumeId: p.id),
                        ),
                      ),
                    ),
                  );
                }),

                if (travelCombos.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    strings.t(
                      '✨ Bonus Travel Layering Combos (${travelCombos.length})',
                      '✨ كومبوهات لايرنج تقدري تعمليها في السفر (${travelCombos.length})',
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...travelCombos.map((rec) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${rec.firstSpray.name} + ${rec.secondSpray.name}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${rec.compatibilityScore}%',
                                    style: TextStyle(
                                      color: AppColors.roseBronze,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${rec.harmonyTag(state.isArabic)} • ${rec.bestOccasion(state.isArabic)}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                rec.sprayTip(state.isArabic),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      )),
                ],
              ],
            ),
    );
  }
}
