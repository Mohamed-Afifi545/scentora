import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';
import '../services/personality_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Future<void> showSharePersonalityCard(
  BuildContext context,
  ScentPersonality personality,
) async {
  final state = AppStateScope.of(context);
  final strings = state.strings;
  final isArabic = state.isArabic;
  final cardKey = GlobalKey();
  final accent = Color(personality.accentHex);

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
              RepaintBoundary(
                key: cardKey,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        const Color(0xFFFAF4EC),
                        accent.withValues(alpha: 0.16),
                        const Color(0xFFF3E6D8),
                      ],
                    ),
                    border: Border.all(color: accent, width: 1.5),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.asset(
                              'assets/logo.png',
                              width: 26,
                              height: 26,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isArabic ? 'شخصيتي العطرية • سينتورا' : 'MY SCENT PERSONALITY • SCENTORA',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: isArabic ? 0.3 : 1.4,
                              color: AppColors.lightTextMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(personality.emoji, style: const TextStyle(fontSize: 48)),
                      const SizedBox(height: 8),
                      Text(
                        personality.title(isArabic),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: AppColors.lightText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        personality.tagline(isArabic),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        personality.desc(isArabic),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: AppColors.lightText,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _Badge(
                            label: '${strings.t("Top Accord", "الأكورد")}: ${personality.topAccord(isArabic)}',
                          ),
                          _Badge(
                            label: '${strings.t("Signature Note", "النوتة")}: ${personality.topNote(isArabic)}',
                          ),
                          _Badge(
                            label: '${strings.t("Fav House", "الدار المفضلة")}: ${personality.favoriteBrand}',
                          ),
                        ],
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
                            final image = await boundary.toImage(pixelRatio: 3.0);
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
                                      'scentora_personality_${DateTime.now().millisecondsSinceEpoch}.png',
                                )
                              ],
                              text:
                                  '${personality.emoji} ${personality.title(isArabic)} — ${personality.tagline(isArabic)}',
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
                    strings.t('Share Personality Story', 'مشاركة كارت شخصيتي العطرية'),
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

class _Badge extends StatelessWidget {
  final String label;
  const _Badge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.lightText,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
