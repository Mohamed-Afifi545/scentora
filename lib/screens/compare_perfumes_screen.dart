import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/layering_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/perfume_bottle_art.dart';
import 'perfume_detail_screen.dart';

class ComparePerfumesScreen extends StatefulWidget {
  final String? initialLeftId;
  final String? initialRightId;

  const ComparePerfumesScreen({
    super.key,
    this.initialLeftId,
    this.initialRightId,
  });

  @override
  State<ComparePerfumesScreen> createState() => _ComparePerfumesScreenState();
}

class _ComparePerfumesScreenState extends State<ComparePerfumesScreen> {
  String? _leftId;
  String? _rightId;

  @override
  void initState() {
    super.initState();
    _leftId = widget.initialLeftId;
    _rightId = widget.initialRightId;
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final all = state.perfumes;

    if (all.length < 2) {
      return Scaffold(
        appBar: AppBar(
          title: Text(strings.t('Compare Perfumes', 'مقارنة عطرين')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('⚖️', style: TextStyle(fontSize: 44)),
                const SizedBox(height: 12),
                Text(
                  strings.t(
                    'Add at least 2 perfumes (owned or wishlist) to compare them side by side!',
                    'ضيفي عطرين على الأقل (في خزانتك أو الأمنيات) عشان تقارني بينهم جنب بعض!',
                  ),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final left = all.firstWhere(
      (p) => p.id == _leftId,
      orElse: () => all.first,
    );
    final right = all.firstWhere(
      (p) => p.id == _rightId && p.id != left.id,
      orElse: () => all.firstWhere((p) => p.id != left.id),
    );

    final leftNotes = left.allNotes.map((n) => n.toLowerCase().trim()).toSet();
    final rightNotes = right.allNotes.map((n) => n.toLowerCase().trim()).toSet();
    final sharedNotes = <String>[];
    for (final n in left.allNotes) {
      if (rightNotes.contains(n.toLowerCase().trim()) &&
          !sharedNotes.any((s) => s.toLowerCase() == n.toLowerCase())) {
        sharedNotes.add(n);
      }
    }

    final leftAccSet = left.accords.map((a) => a.name.toLowerCase().trim()).toSet();
    final rightAccSet = right.accords.map((a) => a.name.toLowerCase().trim()).toSet();
    final sharedAccords = left.accords
        .where((a) => rightAccSet.contains(a.name.toLowerCase().trim()))
        .map((a) => a.name)
        .toList();

    final layeringRec = LayeringEngine.evaluatePair(left, right);
    final unionNotes = {...leftNotes, ...rightNotes}.length;
    final unionAccords = {...leftAccSet, ...rightAccSet}.length;
    final similarity = (((unionAccords == 0 ? 0.0 : sharedAccords.length / unionAccords) * 0.6 +
                (unionNotes == 0 ? 0.0 : sharedNotes.length / unionNotes) * 0.4) *
            100)
        .round()
        .clamp(0, 99);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('Side-by-Side Compare', 'مقارنة عطرين')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          // Pickers Row
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: left.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.t('Perfume 1', 'العطر الأول'),
                    isDense: true,
                  ),
                  items: all
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.name}${p.isWishlist ? " 🛍️" : ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _leftId = v);
                  },
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('⚖️', style: TextStyle(fontSize: 20)),
              ),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: right.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.t('Perfume 2', 'العطر التاني'),
                    isDense: true,
                  ),
                  items: all
                      .where((p) => p.id != left.id)
                      .map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(
                              '${p.name}${p.isWishlist ? " 🛍️" : ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _rightId = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hero Bottles Side-by-Side
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _BottleColumn(
                      perfume: left,
                      isArabic: state.isArabic,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PerfumeDetailScreen(perfumeId: left.id),
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 180,
                    color: theme.colorScheme.outline,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  Expanded(
                    child: _BottleColumn(
                      perfume: right,
                      isArabic: state.isArabic,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PerfumeDetailScreen(perfumeId: right.id),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Similarity & Layering Verdict Banner
          Card(
            color: theme.colorScheme.primary.withValues(alpha: 0.09),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '$similarity%',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          strings.t('DNA Similarity', 'نسبة التشابه'),
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 36,
                    color: theme.colorScheme.outline,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${layeringRec.compatibilityScore}%',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: AppColors.roseBronze,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          strings.t('Layering Match', 'توافق اللايرنج'),
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Performance & Seasons Head-to-Head
          Text(
            strings.t('Performance & Seasons', 'الأداء والمواسم'),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _CompareBarRow(
                    label: strings.longevity,
                    leftVal: left.longevity / 5.0,
                    rightVal: right.longevity / 5.0,
                    leftText: '${left.longevity.toStringAsFixed(1)}/5',
                    rightText: '${right.longevity.toStringAsFixed(1)}/5',
                  ),
                  _CompareBarRow(
                    label: strings.sillage,
                    leftVal: left.sillage / 5.0,
                    rightVal: right.sillage / 5.0,
                    leftText: '${left.sillage.toStringAsFixed(1)}/5',
                    rightText: '${right.sillage.toStringAsFixed(1)}/5',
                  ),
                  const Divider(height: 20),
                  _CompareBarRow(
                    label: strings.spring,
                    leftVal: left.seasons.spring,
                    rightVal: right.seasons.spring,
                    leftText: '${(left.seasons.spring * 100).round()}%',
                    rightText: '${(right.seasons.spring * 100).round()}%',
                  ),
                  _CompareBarRow(
                    label: strings.summer,
                    leftVal: left.seasons.summer,
                    rightVal: right.seasons.summer,
                    leftText: '${(left.seasons.summer * 100).round()}%',
                    rightText: '${(right.seasons.summer * 100).round()}%',
                  ),
                  _CompareBarRow(
                    label: strings.fall,
                    leftVal: left.seasons.fall,
                    rightVal: right.seasons.fall,
                    leftText: '${(left.seasons.fall * 100).round()}%',
                    rightText: '${(right.seasons.fall * 100).round()}%',
                  ),
                  _CompareBarRow(
                    label: strings.winter,
                    leftVal: left.seasons.winter,
                    rightVal: right.seasons.winter,
                    leftText: '${(left.seasons.winter * 100).round()}%',
                    rightText: '${(right.seasons.winter * 100).round()}%',
                  ),
                  const Divider(height: 20),
                  _CompareBarRow(
                    label: strings.day,
                    leftVal: left.dayScore,
                    rightVal: right.dayScore,
                    leftText: '${(left.dayScore * 100).round()}%',
                    rightText: '${(right.dayScore * 100).round()}%',
                  ),
                  _CompareBarRow(
                    label: strings.night,
                    leftVal: left.nightScore,
                    rightVal: right.nightScore,
                    leftText: '${(left.nightScore * 100).round()}%',
                    rightText: '${(right.nightScore * 100).round()}%',
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Shared Accords & Notes
          Text(
            strings.t('Shared DNA', 'المشترك بينهم'),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t('Shared Accords', 'الأكوردز المشتركة'),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  if (sharedAccords.isEmpty)
                    Text(
                      strings.t('No overlapping accords — totally different vibes!', 'مفيش أكوردز مشتركة — طابع مختلف تماماً!'),
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: sharedAccords.map((a) {
                        final c = AppColors.accordColor(a);
                        return Chip(
                          backgroundColor: c.withValues(alpha: 0.2),
                          label: Text(ScentTranslator.accord(a, state.isArabic)),
                        );
                      }).toList(),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    strings.t('Shared Notes', 'النوتات المشتركة'),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  if (sharedNotes.isEmpty)
                    Text(
                      strings.t('No shared notes.', 'مفيش نوتات مشتركة.'),
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: sharedNotes
                          .map((n) => Chip(
                                label: Text(ScentTranslator.note(n, state.isArabic)),
                              ))
                          .toList(),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Unique Notes Side-by-Side
          Text(
            strings.t('What Makes Each Unique', 'الفرق المميز في كل عطر'),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _UniqueNotesCard(
                  title: left.name,
                  notes: left.allNotes
                      .where((n) => !rightNotes.contains(n.toLowerCase().trim()))
                      .toList(),
                  isArabic: state.isArabic,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _UniqueNotesCard(
                  title: right.name,
                  notes: right.allNotes
                      .where((n) => !leftNotes.contains(n.toLowerCase().trim()))
                      .toList(),
                  isArabic: state.isArabic,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottleColumn extends StatelessWidget {
  final Perfume perfume;
  final bool isArabic;
  final VoidCallback onTap;

  const _BottleColumn({
    required this.perfume,
    required this.isArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          PerfumeBottleArt(perfume: perfume, width: 82, height: 108),
          const SizedBox(height: 8),
          Text(
            perfume.brand.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
          Text(
            perfume.name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ScentTranslator.accord(perfume.primaryAccord, isArabic),
            style: theme.textTheme.labelSmall,
          ),
          if (perfume.price != null || perfume.bottleSizeMl != null) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (perfume.bottleSizeMl != null) '${perfume.bottleSizeMl}ml',
                if (perfume.price != null &&
                    !AppStateScope.of(context).hidePrices)
                  '${perfume.price!.toStringAsFixed(0)} ${perfume.currency}',
              ].join(' • '),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompareBarRow extends StatelessWidget {
  final String label;
  final double leftVal;
  final double rightVal;
  final String leftText;
  final String rightText;

  const _CompareBarRow({
    required this.label,
    required this.leftVal,
    required this.rightVal,
    required this.leftText,
    required this.rightText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final leftHigher = leftVal >= rightVal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            child: Text(
              leftText,
              style: TextStyle(
                fontSize: 11,
                fontWeight: leftHigher ? FontWeight.w800 : FontWeight.w500,
                color: leftHigher ? theme.colorScheme.primary : null,
              ),
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: leftVal.clamp(0.05, 1.0),
                  minHeight: 7,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(
                    leftHigher ? theme.colorScheme.primary : AppColors.goldSoft,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 68,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: rightVal.clamp(0.05, 1.0),
                  minHeight: 7,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(
                    !leftHigher ? AppColors.roseBronze : AppColors.roseBronze.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              rightText,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 11,
                fontWeight: !leftHigher ? FontWeight.w800 : FontWeight.w500,
                color: !leftHigher ? AppColors.roseBronze : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UniqueNotesCard extends StatelessWidget {
  final String title;
  final List<String> notes;
  final bool isArabic;

  const _UniqueNotesCard({
    required this.title,
    required this.notes,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (notes.isEmpty)
              const Text('—')
            else
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: notes
                    .take(8)
                    .map((n) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            ScentTranslator.note(n, isArabic),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ))
                    .toList(),
              ),
          ],
        ),
      ),
    );
  }
}
