import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'perfume_bottle_art.dart';

Future<void> showShareShelfCard(BuildContext context) async {
  final state = AppStateScope.of(context);
  final strings = state.strings;
  final owned = state.ownedPerfumes;
  if (owned.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(strings.t(
          'Add perfumes to your wardrobe first to share your shelf!',
          'ضيفي عطور في خزانتك الأول عشان تعملي صورة الرف!',
        )),
      ),
    );
    return;
  }

  final cardKey = GlobalKey();
  String mode = state.trayPerfumes.isNotEmpty
      ? 'tray'
      : owned.any((p) => p.isFavorite)
          ? 'favorites'
          : 'showcase';

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      bool isSharing = false;
      return StatefulBuilder(
        builder: (ctx, setModal) {
          List<Perfume> bottles;
          String subtitle;
          if (mode == 'tray' && state.trayPerfumes.isNotEmpty) {
            bottles = state.trayPerfumes.take(6).toList();
            subtitle = strings.t('My Monthly Perfume Tray', 'صينية عطوري هذا الشهر');
          } else if (mode == 'favorites' && owned.any((p) => p.isFavorite)) {
            bottles = owned.where((p) => p.isFavorite).take(6).toList();
            subtitle = strings.t('My Top Favorites', 'أفضل عطور خزانتي');
          } else {
            bottles = owned.take(6).toList();
            subtitle = strings.t('My Perfume Wardrobe', 'رف عطوري المميز');
          }

          // Top Accord DNA
          final accCounts = <String, int>{};
          for (final p in owned) {
            if (p.accords.isNotEmpty) {
              final k = p.accords.first.name;
              accCounts[k] = (accCounts[k] ?? 0) + 1;
            }
          }
          String topAccord = '';
          if (accCounts.isNotEmpty) {
            final sorted = accCounts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));
            topAccord = ScentTranslator.accord(sorted.first.key, state.isArabic);
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      if (state.trayPerfumes.isNotEmpty)
                        ButtonSegment(
                          value: 'tray',
                          label: Text(strings.t('Tray', 'الصينية')),
                        ),
                      if (owned.any((p) => p.isFavorite))
                        ButtonSegment(
                          value: 'favorites',
                          label: Text(strings.t('Favorites', 'المفضلة')),
                        ),
                      ButtonSegment(
                        value: 'showcase',
                        label: Text(strings.t('Top 6', 'أول 6')),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (v) => setModal(() => mode = v.first),
                  ),
                  const SizedBox(height: 14),
                  RepaintBoundary(
                    key: cardKey,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFFAF4EC),
                            Color(0xFFF3E6D8),
                            Color(0xFFEADACB),
                          ],
                        ),
                        border: Border.all(color: AppColors.gold, width: 1.5),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(
                                  'assets/logo.png',
                                  width: 28,
                                  height: 28,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                state.isArabic ? 'سينتورا' : 'SCENTORA',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: state.isArabic ? 0.5 : 2.2,
                                  color: AppColors.lightText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '✨ $subtitle',
                            style: const TextStyle(
                              color: AppColors.goldDeep,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 14,
                            alignment: WrapAlignment.center,
                            children: bottles.map((p) {
                              return SizedBox(
                                width: 86,
                                child: Column(
                                  children: [
                                    PerfumeBottleArt(
                                      perfume: p,
                                      width: 68,
                                      height: 88,
                                      borderRadius: 12,
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      p.name,
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.lightText,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      p.brand,
                                      maxLines: 1,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.lightTextMuted,
                                        fontSize: 9.5,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              [
                                strings.scentsCount(owned.length),
                                if (topAccord.isNotEmpty)
                                  '${strings.t("Signature", "بصمتي")}: $topAccord',
                                if (state.totalCompliments > 0)
                                  '👏 ${state.totalCompliments}',
                              ].join('  •  '),
                              style: const TextStyle(
                                color: AppColors.lightText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: isSharing
                          ? null
                          : () async {
                              setModal(() => isSharing = true);
                              try {
                                final boundary = cardKey.currentContext!
                                    .findRenderObject() as RenderRepaintBoundary;
                                final image =
                                    await boundary.toImage(pixelRatio: 3.0);
                                final byteData = await image.toByteData(
                                  format: ui.ImageByteFormat.png,
                                );
                                final bytes = byteData!.buffer.asUint8List();
                                await Share.shareXFiles(
                                  [
                                    XFile.fromData(
                                      bytes,
                                      mimeType: 'image/png',
                                      name:
                                          'scentora_shelf_${DateTime.now().millisecondsSinceEpoch}.png',
                                    )
                                  ],
                                  text:
                                      '$subtitle — ${bottles.map((b) => b.name).join(", ")}',
                                );
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Share error: $e')),
                                  );
                                }
                              } finally {
                                if (ctx.mounted) setModal(() => isSharing = false);
                              }
                            },
                      icon: const Icon(Icons.share_rounded),
                      label: Text(strings.t('Share My Shelf Card', 'مشاركة صورة رف عطوري')),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
