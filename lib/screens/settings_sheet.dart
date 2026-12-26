import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/reminder_service.dart';
import '../services/update_service.dart';
import '../state/app_state.dart';
import '../widgets/cloud_sync_card.dart';
import '../widgets/update_dialog.dart';

Future<void> showSettingsSheet(BuildContext context) async {
  final state = AppStateScope.of(context);
  final apiKeyCtrl = TextEditingController(text: state.geminiApiKey);
  final tavilyKeyCtrl = TextEditingController(text: state.tavilyApiKey);
  final versionFuture = UpdateService.getCurrentVersion();
  bool checkingUpdate = false;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return AnimatedBuilder(
        animation: state,
        builder: (ctx, _) {
          final strings = state.strings;
          final theme = Theme.of(ctx);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 28,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Text(strings.settings, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 14),

                // Google Account & Private Google Drive Cloud Sync (+ Photos!)
                const CloudSyncCard(),
                const SizedBox(height: 18),

                // Language Toggle (English default <-> Arabic RTL)
                Text(strings.language, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('English (LTR)')),
                    ButtonSegment(value: true, label: Text('العربية (RTL)')),
                  ],
                  selected: {state.isArabic},
                  onSelectionChanged: (v) => state.setLanguage(v.first),
                ),

                const SizedBox(height: 18),

                // Theme Toggle (Warm Boutique Light <-> Obsidian Dark)
                Text(strings.appearance, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.light_mode_outlined, size: 17),
                      label: Text(strings.lightMode),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: const Icon(Icons.dark_mode_outlined, size: 17),
                      label: Text(strings.darkMode),
                    ),
                  ],
                  selected: {state.isDarkMode},
                  onSelectionChanged: (v) => state.setDarkMode(v.first),
                ),

                const SizedBox(height: 18),

                // UI Style Toggle (Browser Boutique Style <-> Classic Mobile Material Style)
                Text(
                  strings.t('UI & Icon Style', 'ستايل الواجهة والأيقونات'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(strings.t('✨ Boutique', '✨ ستايل البراوزر')),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: const Icon(Icons.phone_android_rounded, size: 16),
                      label: Text(strings.t('Classic', 'كلاسيكي')),
                    ),
                  ],
                  selected: {state.isBoutiqueStyle},
                  onSelectionChanged: (v) => state.setBoutiqueStyle(v.first),
                ),

                const SizedBox(height: 12),

                // Optional Local Offline Perfume Database Toggle
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    strings.t(
                      'Offline Perfume Database (23,800+)',
                      'قاعدة بيانات العطور المحلية (+23,800)',
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    strings.t(
                      'Enable instant offline search suggestions when adding perfumes',
                      'تفعيل اقتراحات البحث الفوري أوفلاين عند إضافة عطر جديد',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  value: state.useOfflineDatabase,
                  onChanged: (v) => state.setUseOfflineDatabase(v),
                ),

                // Privacy Mode: Hide Prices & Collection Value
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    strings.t(
                      '👁️ Hide Prices & Collection Value',
                      '👁️ إخفاء الأسعار وقيمة المجموعة',
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    strings.t(
                      'Mask bottle prices when showing your shelf to friends',
                      'إخفاء أسعار العطور مؤقتاً لو بتفرّجي حد على مجموعتك',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  value: state.hidePrices,
                  onChanged: (v) => state.setHidePrices(v),
                ),

                // Daily Morning Local Notification Reminder
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    strings.t(
                      '🔔 Daily Scent Check-in (9:00 AM)',
                      '🔔 تذكير يومي الصبح لعطر النهاردة (9 ص)',
                    ),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    strings.t(
                      'Offline morning nudge to pick & log your Scent of the Day',
                      'إشعار محلي بدون إنترنت يفكّرك تختاري وتسجلي عطر النهاردة',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  value: state.dailyReminderEnabled,
                  onChanged: (v) async {
                    await state.setDailyReminderEnabled(v);
                    await ReminderService.setDailyMorningReminder(
                      enabled: v,
                      title: strings.t(
                        '✨ What are you wearing today?',
                        '✨ هترشّي إيه النهاردة؟',
                      ),
                      body: strings.t(
                        'Open Scentora to pick today\'s perfume or layering combo!',
                        'افتحي سينتورا واختاري عطر أو كومبو النهاردة وسجليه في تقويمك!',
                      ),
                    );
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            v
                                ? strings.t(
                                    '🔔 Daily 9:00 AM reminder enabled!',
                                    '🔔 تم تفعيل التذكير اليومي الساعة 9 صباحاً!',
                                  )
                                : strings.t(
                                    'Daily reminder turned off.',
                                    'تم إيقاف التذكير اليومي.',
                                  ),
                          ),
                        ),
                      );
                    }
                  },
                ),

                const SizedBox(height: 18),

                // Gemini API Key for AI Auto-Fill
                Text(
                  strings.t('Gemini API Key (AI Auto-Fill)', 'مفتاح Gemini API (للتعبئة بالذكاء الاصطناعي)'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: apiKeyCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          hintText: 'AIza...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        await state.setGeminiApiKey(apiKeyCtrl.text);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.save)),
                          );
                        }
                      },
                      child: Text(strings.save),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Optional Tavily API Key for Live Web-Grounded AI Search (Free 1,000/mo)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        strings.t(
                          'Live Web Search Key (Tavily — Free)',
                          'مفتاح البحث اللايف على الويب (Tavily — مجاني)',
                        ),
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final uri = Uri.parse('https://app.tavily.com/home');
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      },
                      child: Text(strings.t('Get Free Key ↗', 'مفتاح مجاني ↗')),
                    ),
                  ],
                ),
                Text(
                  strings.t(
                    'Lets AI Search find brand-new 2025/2026 perfumes live on the web (1,000 free searches/mo).',
                    'بيخلي بحث الـ AI يلاقي أحدث عطور 2025/2026 لايف على الإنترنت (1,000 بحث مجاني شهرياً).',
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: tavilyKeyCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          hintText: 'tvly-...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonal(
                      onPressed: () async {
                        await state.setTavilyApiKey(tavilyKeyCtrl.text);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(strings.t(
                                'Live Web Search key saved!',
                                'تم حفظ مفتاح البحث اللايف!',
                              )),
                            ),
                          );
                        }
                      },
                      child: Text(strings.save),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // JSON Import & Export
                Text(
                  strings.t('JSON Import & Export', 'استيراد وتصدير ملف JSON'),
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.custom,
                            allowedExtensions: ['json'],
                            withData: true,
                          );
                          final fileBytes = result?.files.single.bytes;
                          if (fileBytes == null) {
                            return;
                          }
                          try {
                            final content = utf8.decode(fileBytes);
                            final count = await state.importWardrobeJson(content);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(strings.t(
                                    'Imported $count perfume(s) from JSON!',
                                    'تم استيراد $count عطر من ملف الـ JSON!',
                                  )),
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('JSON Import Error: $e')),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.file_download_outlined, size: 18),
                        label: Text(strings.t('Import JSON', 'استيراد JSON')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final exported = state.exportWardrobeJson();
                          await Clipboard.setData(ClipboardData(text: exported));
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(strings.t(
                                  'Wardrobe JSON copied to clipboard!',
                                  'تم نسخ ملف JSON للخزانة في الحافظة!',
                                )),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.file_upload_outlined, size: 18),
                        label: Text(strings.t('Export JSON', 'تصدير JSON')),
                      ),
                    ),
                  ],
                ),

                if (kIsWeb) ...[
                  const SizedBox(height: 16),
                  Text(
                    strings.t(
                      'Web Preview Samples',
                      'بيانات العينات (نسخة الويب)',
                    ),
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            await state.restoreSamplePerfumes();
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(strings.t(
                                    'Sample wardrobe loaded!',
                                    'تم تحميل العطور التجريبية!',
                                  )),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                          label: Text(strings.t('Load Samples', 'تحميل العينات')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: state.hasSamplePerfumes
                              ? () async {
                                  await state.clearSamplePerfumes();
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(strings.t(
                                          'Sample perfumes cleared.',
                                          'تم مسح العطور التجريبية.',
                                        )),
                                      ),
                                    );
                                  }
                                }
                              : null,
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: Text(strings.t('Clear Samples', 'مسح العينات')),
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 22),
                const Divider(),
                const SizedBox(height: 12),

                // App Updates (Clean, no repo details exposed)
                StatefulBuilder(
                  builder: (innerCtx, setInnerState) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              strings.t(
                                '🚀 App Updates',
                                '🚀 تحديثات التطبيق',
                              ),
                              style: theme.textTheme.labelLarge,
                            ),
                            FutureBuilder<String>(
                              future: versionFuture,
                              builder: (_, snap) {
                                final ver = snap.data ?? UpdateService.fallbackVersion;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'v$ver',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          strings.t(
                            'Automatically notifies you when a new version of Scentora is ready — updates in-place without losing your perfumes.',
                            'بيبعتلك إشعار تلقائي أول ما ينزل إصدار جديد من سينتورا — وبيحدّث في مكانه من غير ما يمسح أي عطر.',
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: checkingUpdate
                                ? null
                                : () async {
                                    setInnerState(() => checkingUpdate = true);
                                    final res = await state.checkForUpdates(
                                      silent: false,
                                    );
                                    if (!innerCtx.mounted) return;
                                    setInnerState(() => checkingUpdate = false);
                                    if (!ctx.mounted) return;

                                    if (res.status ==
                                            UpdateCheckStatus.updateAvailable &&
                                        res.update != null) {
                                      await showUpdateDialog(ctx, res.update!);
                                    } else if (res.status ==
                                        UpdateCheckStatus.upToDate) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(strings.t(
                                            '✅ You are on the latest version (v${res.currentVersion})!',
                                            '✅ إنتِ بالفعل على أحدث إصدار (v${res.currentVersion})!',
                                          )),
                                        ),
                                      );
                                    } else if (res.status ==
                                        UpdateCheckStatus.noReleases) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(strings.t(
                                            'No updates available right now.',
                                            'مفيش تحديثات متاحة حالياً.',
                                          )),
                                        ),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(strings.t(
                                            'Could not check for updates. Please check your internet connection.',
                                            'تعذر فحص التحديثات. تأكدي من اتصالك بالإنترنت.',
                                          )),
                                        ),
                                      );
                                    }
                                  },
                            icon: checkingUpdate
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(
                              checkingUpdate
                                  ? strings.t('Checking...', 'جاري الفحص...')
                                  : strings.t(
                                      'Check for Updates',
                                      'البحث عن تحديثات',
                                    ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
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
