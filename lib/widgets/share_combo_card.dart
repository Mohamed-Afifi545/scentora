import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'perfume_bottle_art.dart';

Future<void> showShareComboCard({
  required BuildContext context,
  required Perfume firstSpray,
  required Perfume secondSpray,
  Perfume? thirdSpray,
  int? compatibilityScore,
  String? harmonyTag,
  String? occasion,
}) async {
  final state = AppStateScope.of(context);
  final strings = state.strings;
  final cardKey = GlobalKey();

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
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Capturable Luxury Story Card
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
                        Color(0xFFEDE0D4),
                      ],
                    ),
                    border: Border.all(color: AppColors.gold, width: 1.4),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Brand Header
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
                      const SizedBox(height: 6),
                      if (harmonyTag != null && harmonyTag.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            compatibilityScore != null
                                ? '✨ $harmonyTag • $compatibilityScore% ${strings.matchScore}'
                                : '✨ $harmonyTag',
                            style: const TextStyle(
                              color: AppColors.goldDeep,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      // Bottles Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _CardBottleSlot(step: strings.t('1st', '١'), perfume: firstSpray),
                          const Text(
                            '+',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.goldDeep,
                            ),
                          ),
                          _CardBottleSlot(step: strings.t('2nd', '٢'), perfume: secondSpray),
                          if (thirdSpray != null) ...[
                            const Text(
                              '+',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: AppColors.goldDeep,
                              ),
                            ),
                            _CardBottleSlot(step: strings.t('3rd', '٣'), perfume: thirdSpray),
                          ],
                        ],
                      ),
                      if (occasion != null && occasion.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          '✨ $occasion',
                          style: const TextStyle(
                            color: AppColors.lightTextMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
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
                            final image = await boundary.toImage(pixelRatio: 3.0);
                            final byteData = await image.toByteData(
                              format: ui.ImageByteFormat.png,
                            );
                            final bytes = byteData!.buffer.asUint8List();
                            final summary = thirdSpray != null
                                ? 'My Scentora 3-Step Combo: 1️⃣ ${firstSpray.name} + 2️⃣ ${secondSpray.name} + 3️⃣ ${thirdSpray.name}'
                                : 'My Scentora Layering Combo: 1️⃣ ${firstSpray.name} + 2️⃣ ${secondSpray.name}';
                            await Share.shareXFiles(
                              [
                                XFile.fromData(
                                  bytes,
                                  mimeType: 'image/png',
                                  name:
                                      'scentora_combo_${DateTime.now().millisecondsSinceEpoch}.png',
                                )
                              ],
                              text: summary,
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
                  label: Text(
                    strings.t('Share Combo Card', 'مشاركة كارت الكومبو'),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _CardBottleSlot extends StatelessWidget {
  final String step;
  final Perfume perfume;

  const _CardBottleSlot({required this.step, required this.perfume});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.lightText,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              step,
              style: const TextStyle(
                color: AppColors.goldSoft,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          PerfumeBottleArt(
            perfume: perfume,
            width: 68,
            height: 88,
            borderRadius: 12,
          ),
          const SizedBox(height: 6),
          Text(
            perfume.name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.lightText,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            perfume.brand,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.lightTextMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
