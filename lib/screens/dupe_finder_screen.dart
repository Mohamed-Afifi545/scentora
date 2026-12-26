import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/offline_catalog_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/perfume_bottle_art.dart';

class DupeFinderScreen extends StatefulWidget {
  final Perfume target;

  const DupeFinderScreen({super.key, required this.target});

  @override
  State<DupeFinderScreen> createState() => _DupeFinderScreenState();
}

class _DupeFinderScreenState extends State<DupeFinderScreen> {
  bool _loading = true;
  List<CatalogDupeMatch> _matches = [];

  @override
  void initState() {
    super.initState();
    _search();
  }

  Future<void> _search() async {
    final res = await OfflineCatalogService.findSimilarInCatalog(
      widget.target,
      limit: 15,
    );
    if (mounted) {
      setState(() {
        _matches = res;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.t('Dupes & Similar Scents', 'بدائل وعطور شبيهة')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          // Target Header
          Card(
            color: theme.colorScheme.primary.withValues(alpha: 0.08),
            child: ListTile(
              leading: PerfumeBottleArt(
                perfume: widget.target,
                width: 44,
                height: 58,
                borderRadius: 10,
              ),
              title: Text(
                widget.target.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${widget.target.brand} • ${strings.t("Scanning 23,800+ offline scents", "بحث فوري في +23,800 عطر أوفلاين")}',
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_matches.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  strings.t(
                    'Add more accords or pyramid notes to this perfume to discover close alternatives.',
                    'ضيفي نوتات أو أكوردات أكتر للعطر ده عشان نلاقي أقرب بدائل وعطور شبيهة ليه.',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ..._matches.map((m) {
              final e = m.entry;
              final alreadySaved = state.perfumes.any((p) =>
                  p.name.toLowerCase() == e.name.toLowerCase() &&
                  p.brand.toLowerCase() == e.brand.toLowerCase());
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                AppColors.accordColor(e.primaryAccord)
                                    .withValues(alpha: 0.2),
                            child: Text(
                              '${m.similarityPercent}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.accordColor(e.primaryAccord),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.brand.toUpperCase(),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10,
                                  ),
                                ),
                                Text(
                                  e.name,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (m.sharedAccords.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: m.sharedAccords.take(5).map((a) {
                            final c = AppColors.accordColor(a);
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                ScentTranslator.accord(a, state.isArabic),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: c,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      if (m.sharedNotes.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${strings.t("Shared notes", "نوتات مشتركة")}: ${m.sharedNotes.take(6).map((n) => ScentTranslator.note(n, state.isArabic)).join(" · ")}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (e.url.isNotEmpty)
                            TextButton.icon(
                              onPressed: () async {
                                final uri = Uri.tryParse(e.url);
                                if (uri != null) {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                              },
                              icon: const Icon(Icons.open_in_new_rounded, size: 15),
                              label: Text(strings.t('Fragrantica', 'فراغرانتيكا')),
                            ),
                          const SizedBox(width: 6),
                          FilledButton.tonalIcon(
                            onPressed: alreadySaved
                                ? null
                                : () async {
                                    final draft = e.toPerfume().copyWith(
                                          isWishlist: true,
                                        );
                                    await state.addPerfume(draft);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(strings.t(
                                            'Added ${e.name} to Wishlist!',
                                            'تمت إضافة ${e.name} لقائمة الأمنيات!',
                                          )),
                                        ),
                                      );
                                    }
                                  },
                            icon: Icon(
                              alreadySaved
                                  ? Icons.check_rounded
                                  : Icons.shopping_bag_outlined,
                              size: 16,
                            ),
                            label: Text(
                              alreadySaved
                                  ? strings.t('In Collection', 'موجود عندك')
                                  : strings.t('Save to Wishlist', 'حفظ في الأمنيات'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
