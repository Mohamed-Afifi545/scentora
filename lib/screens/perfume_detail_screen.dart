import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_strings.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/reminder_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/accord_bars.dart';
import '../widgets/notes_pyramid.dart';
import '../widgets/perfume_bottle_art.dart';
import '../widgets/save_combo_dialog.dart';
import '../widgets/share_combo_card.dart';
import 'add_edit_perfume_screen.dart';
import 'closet_map_screen.dart';
import 'compare_perfumes_screen.dart';
import 'dupe_finder_screen.dart';

class PerfumeDetailScreen extends StatelessWidget {
  final String perfumeId;

  const PerfumeDetailScreen({super.key, required this.perfumeId});

  Future<void> _openFragrantica(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(url)),
      );
    }
  }

  Future<void> _pickPhoto(BuildContext context, AppState state, Perfume perfume) async {
    final strings = state.strings;
    final picker = ImagePicker();
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                Icons.auto_awesome_rounded,
                color: Theme.of(ctx).colorScheme.primary,
              ),
              title: Text(
                strings.t(
                  'Auto-Fetch Official Bottle Photo',
                  'جلب صورة الإزازة الرسمية تلقائياً',
                ),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                strings.t(
                  'Instant match by URL, catalog, or online search',
                  'بحث فوري بالرابط أو قاعدة البيانات أو الإنترنت',
                ),
              ),
              onTap: () async {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 2),
                    content: Text(strings.t(
                      'Searching official bottle photo...',
                      'جاري جلب صورة الإزازة...',
                    )),
                  ),
                );
                final ok = await state.autoRestorePhotoForPerfume(perfume.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        ok
                            ? strings.t(
                                '✨ Official bottle photo restored!',
                                '✨ تم جلب صورة الإزازة بنجاح!',
                              )
                            : strings.t(
                                'No match found automatically — pick from gallery or camera.',
                                'ملقيناش صورة تلقائياً — اختار من المعرض أو الكاميرا.',
                              ),
                      ),
                    ),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(strings.fromGallery),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await picker.pickImage(source: ImageSource.gallery);
                if (file != null) {
                  await state.updatePerfumePhoto(perfume.id, file.path);
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(strings.fromCamera),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await picker.pickImage(source: ImageSource.camera);
                if (file != null) {
                  await state.updatePerfumePhoto(perfume.id, file.path);
                }
              },
            ),
            if (perfume.imagePath != null)
              ListTile(
                leading: const Icon(Icons.auto_fix_high_outlined),
                title: Text(strings.removePhoto),
                onTap: () async {
                  Navigator.pop(ctx);
                  await state.updatePerfumePhoto(perfume.id, null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showArchiveSheet(
    BuildContext context,
    AppState state,
    Perfume perfume,
  ) async {
    final s = state.strings;
    String status = 'finished';
    bool? wouldRepurchase = true;

    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.t('Move to Archive', 'نقل العطر للأرشيف'),
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                s.t(
                  'Keep all notes, memories & compliments without cluttering your active shelf.',
                  'هيحتفظ بكل النوتات والذكريات والإطراءات بتاعته بعيد عن رف الاستخدام اليومي.',
                ),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'finished',
                    label: Text(s.t('Empty / Finished', 'خلصت الإزازة')),
                  ),
                  ButtonSegment(
                    value: 'decluttered',
                    label: Text(s.t('Gifted / Sold', 'أهديته / بعته')),
                  ),
                ],
                selected: {status},
                onSelectionChanged: (v) => setModal(() => status = v.first),
              ),
              const SizedBox(height: 14),
              Text(
                s.t('Would you repurchase it?', 'هل هتشتريه تاني؟'),
                style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(s.t('✅ Yes, Love It', '✅ أيوة أكيد')),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(s.t('❌ No, Pass', '❌ لأ مش هكرره')),
                  ),
                ],
                selected: {wouldRepurchase ?? true},
                onSelectionChanged: (v) =>
                    setModal(() => wouldRepurchase = v.first),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    await state.archivePerfume(
                      perfume.id,
                      status: status,
                      wouldRepurchase: wouldRepurchase,
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(s.t(
                            'Moved ${perfume.name} to Archive!',
                            'تم نقل ${perfume.name} للأرشيف!',
                          )),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(s.t('Archive Bottle', 'حفظ في الأرشيف')),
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
    final perfume = state.getPerfumeById(perfumeId);

    if (perfume == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(strings.noSearchResults)),
      );
    }

    final layeringRecs = state.layeringMatchesFor(perfume);
    final closetLoc = state.locatePerfumeInCloset(perfume.id);
    final matchedCats = state.categories
        .where((c) => perfume.categoryIds.contains(c.id))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(perfume.brand),
        actions: [
          if (!perfume.isWishlist && !perfume.isArchived)
            IconButton(
              tooltip: strings.t('Locate in Closet', 'فين في الدولاب؟'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClosetMapScreen(
                    initialHighlightIds: [perfume.id],
                  ),
                ),
              ),
              icon: Icon(
                Icons.my_location_rounded,
                color: closetLoc != null ? theme.colorScheme.primary : null,
              ),
            ),
          if (state.perfumes.length >= 2)
            IconButton(
              tooltip: strings.t('Compare', 'مقارنة'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ComparePerfumesScreen(
                    initialLeftId: perfume.id,
                  ),
                ),
              ),
              icon: const Icon(Icons.compare_arrows_rounded),
            ),
          IconButton(
            onPressed: () => state.toggleFavorite(perfume.id),
            icon: Icon(
              perfume.isFavorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: perfume.isFavorite ? const Color(0xFFC95A74) : null,
            ),
          ),
          IconButton(
            tooltip: strings.editPerfume,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEditPerfumeScreen(existingPerfume: perfume),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: strings.deletePerfume,
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(strings.deletePerfume),
                  content: Text(strings.deleteConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(strings.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(strings.delete),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await state.deletePerfume(perfume.id);
                if (context.mounted) Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Hero Card: Bottle Art / Real Photo + Title + Categories
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => _pickPhoto(context, state, perfume),
                    child: Stack(
                      children: [
                        PerfumeBottleArt(
                          perfume: perfume,
                          width: 112,
                          height: 152,
                          borderRadius: 16,
                        ),
                        PositionedDirectional(
                          bottom: 6,
                          end: 6,
                          child: Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface.withValues(alpha: 0.9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt_outlined, size: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          perfume.brand.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          perfume.name,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                ScentTranslator.concentration(
                                  perfume.concentration,
                                  state.isArabic,
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (perfume.bottleSizeMl != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${perfume.bottleSizeMl} ${strings.t("ml", "مل")}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            if (perfume.complimentsCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFC95A74)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '👏 ${perfume.complimentsCount}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFC95A74),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (matchedCats.isNotEmpty)
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: matchedCats.map((c) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(c.colorValue).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  c.label(state.isArabic),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Color(c.colorValue),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Closet Location Quick Banner (if placed on a shelf!)
          if (closetLoc != null && !perfume.isWishlist && !perfume.isArchived)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ClosetMapScreen(
                      initialHighlightIds: [perfume.id],
                    ),
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.my_location_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${closetLoc.shelf.name} • ${closetLoc.depthZone(state.isArabic)} • ${closetLoc.horizZone(state.isArabic)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (closetLoc.frontNeighbor != null ||
                                closetLoc.leftNeighbor != null ||
                                closetLoc.rightNeighbor != null)
                              Text(
                                [
                                  if (closetLoc.frontNeighbor != null)
                                    strings.t(
                                      'Behind ${closetLoc.frontNeighbor!.name}',
                                      'ورا ${closetLoc.frontNeighbor!.name}',
                                    ),
                                  if (closetLoc.leftNeighbor != null)
                                    strings.t(
                                      'Right of ${closetLoc.leftNeighbor!.name}',
                                      'يمين ${closetLoc.leftNeighbor!.name}',
                                    ),
                                  if (closetLoc.rightNeighbor != null)
                                    strings.t(
                                      'Left of ${closetLoc.rightNeighbor!.name}',
                                      'شمال ${closetLoc.rightNeighbor!.name}',
                                    ),
                                ].join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 14),

          // Direct Fragrantica Link + Wear Today / Move to Wardrobe
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openFragrantica(context, perfume.resolvedFragranticaUrl),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: Text(strings.openFragrantica),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              if (perfume.isWishlist)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      await state.moveWishlistToWardrobe(perfume.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(strings.t(
                              'Moved to your Wardrobe!',
                              'تم نقله لخزانة عطورك!',
                            )),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.shopping_bag_outlined, size: 17),
                    label: Text(strings.t('Bought It!', 'اشتريته!')),
                  ),
                )
              else
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      await state.logScentOfTheDay(perfumeIds: [perfume.id]);
                      final hours =
                          ReminderService.suggestedReapplyHours(perfume.longevity);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            duration: const Duration(seconds: 5),
                            content: Text(strings.t(
                              'Logged ${perfume.name} as Scent of the Day!',
                              'تم تسجيل ${perfume.name} كعطر النهاردة!',
                            )),
                            action: SnackBarAction(
                              label: strings.t('🔔 Remind ${hours}h', '🔔 ذكّرني بعد $hours س'),
                              onPressed: () async {
                                await ReminderService.scheduleAfter(
                                  id: perfume.id.hashCode.abs() % 50000 + 1000,
                                  delay: Duration(hours: hours),
                                  title: strings.t(
                                    'Time to Refresh ${perfume.name} ✨',
                                    'وقت تجديد رشّة ${perfume.name} ✨',
                                  ),
                                  body: strings.t(
                                    'It\'s been $hours hours — add a fresh mist to keep your sillage glowing!',
                                    'عدّى $hours ساعات — جدّدي رشتك عشان الفوحان يفضل ثابت معاكي!',
                                  ),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(strings.t(
                                        '🔔 Reminder set for $hours hours from now!',
                                        '🔔 تم ضبط التذكير بعد $hours ساعات!',
                                      )),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                    label: Text(strings.t('Wear Today', 'لبسته النهاردة')),
                  ),
                ),
            ],
          ),

          // Find Dupes (23,800+ Offline DB) + Archive / Restore
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => DupeFinderScreen(target: perfume),
                    ),
                  ),
                  icon: const Icon(Icons.search_rounded, size: 17),
                  label: Text(
                    strings.t('Find Dupes', 'بدائل شبيهة'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (!perfume.isWishlist) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => perfume.isArchived
                        ? state.restoreFromArchive(perfume.id)
                        : _showArchiveSheet(context, state, perfume),
                    icon: Icon(
                      perfume.isArchived
                          ? Icons.unarchive_outlined
                          : Icons.inventory_2_outlined,
                      size: 17,
                    ),
                    label: Text(
                      perfume.isArchived
                          ? strings.t('Restore', 'استعادة للخزانة')
                          : strings.t('Archive', 'نقل للأرشيف'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),

          if (perfume.isArchived) ...[
            const SizedBox(height: 10),
            Card(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Text('📦', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        [
                          perfume.archiveStatus == 'decluttered'
                              ? strings.t('Archived (Gifted / Sold)', 'في الأرشيف (مُهدى / مباع)')
                              : strings.t('Archived (Finished Empty)', 'في الأرشيف (إزازة خلصت)'),
                          if (perfume.wouldRepurchase != null)
                            perfume.wouldRepurchase!
                                ? strings.t('✅ Would Repurchase', '✅ يستاهل إعادة الشراء')
                                : strings.t('❌ Won\'t Repurchase', '❌ مش هكرره'),
                        ].join(' • '),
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

          // #5 Anti-Redundancy Buy Guard + Budget Impact Check (Wishlist)
          if (perfume.isWishlist) ...[
            const SizedBox(height: 16),
            Builder(builder: (ctx) {
              final report = state.analyzeRedundancy(perfume);
              final isHigh = report.verdictLevel == 'high';
              final isMod = report.verdictLevel == 'moderate';
              final accent = isHigh
                  ? Colors.red.shade600
                  : isMod
                      ? Colors.orange.shade700
                      : Colors.green.shade700;
              final verdictLabel = isHigh
                  ? strings.t(
                      '🚨 High Overlap (${report.maxOverlapPercent}%)',
                      '🚨 تكرار عالي (${report.maxOverlapPercent}%)',
                    )
                  : isMod
                      ? strings.t(
                          '⚠️ Moderate Overlap (${report.maxOverlapPercent}%)',
                          '⚠️ تشابه متوسط (${report.maxOverlapPercent}%)',
                        )
                      : strings.t(
                          '✅ Unique Addition (${report.maxOverlapPercent}%)',
                          '✅ إضافة جديدة ومميزة (${report.maxOverlapPercent}%)',
                        );

              return Card(
                color: accent.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: accent.withValues(alpha: 0.35)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.t(
                                '🛡️ Anti-Redundancy Buy Guard',
                                '🛡️ فلتر منع الشراء المتكرر',
                              ),
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              verdictLabel,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: (report.maxOverlapPercent / 100.0).clamp(0.0, 1.0),
                          minHeight: 7,
                          color: accent,
                          backgroundColor: accent.withValues(alpha: 0.16),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (report.matches.isEmpty)
                        Text(
                          strings.t(
                            'Unique addition! Nothing in your current wardrobe closely overlaps with this scent.',
                            'إضافة مميزة ومش مكررة! مفيش عطر في خزانتك قريب أوي من الريحة دي.',
                          ),
                          style: theme.textTheme.bodySmall,
                        )
                      else ...[
                        Text(
                          isHigh
                              ? strings.t(
                                  'You already own very similar DNA — consider sampling first or skipping:',
                                  'عندك بالفعل عطر/عطور قريبة جداً منه — فكّر مرتين قبل ما تشتري إزازة كاملة:',
                                )
                              : strings.t(
                                  'Closest bottles already in your wardrobe:',
                                  'أقرب عطور موجودة بالفعل في خزانتك:',
                                ),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        ...report.matches.take(4).map((m) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${m.perfume.name} (${m.perfume.brand})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: m.similarityPercent >= 70
                                          ? Colors.red.withValues(alpha: 0.16)
                                          : m.similarityPercent >= 45
                                              ? Colors.orange.withValues(alpha: 0.18)
                                              : theme.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '${m.similarityPercent}%',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: strings.t('Compare', 'مقارنة'),
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ComparePerfumesScreen(
                                          initialLeftId: perfume.id,
                                          initialRightId: m.perfume.id,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.compare_arrows_rounded,
                                      size: 18,
                                    ),
                                  ),
                                ],
                              ),
                            )),
                      ],
                      if (report.budgetConfigured &&
                          !state.hidePrices &&
                          perfume.price != null &&
                          perfume.currency == state.budgetCurrency) ...[
                        const Divider(height: 16),
                        Row(
                          children: [
                            Icon(
                              report.exceedsBudget
                                  ? Icons.warning_amber_rounded
                                  : Icons.account_balance_wallet_outlined,
                              size: 17,
                              color: report.exceedsBudget
                                  ? Colors.red.shade600
                                  : Colors.green.shade700,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                report.exceedsBudget
                                    ? strings.t(
                                        'Buying this exceeds your yearly budget by ${report.remainingBudgetAfterBuy!.abs().toStringAsFixed(0)} ${state.budgetCurrency}!',
                                        'شراء العطر ده هيتجاوز ميزانيتك السنوية بـ ${report.remainingBudgetAfterBuy!.abs().toStringAsFixed(0)} ${state.budgetCurrency}!',
                                      )
                                    : strings.t(
                                        'Fits your budget! ${report.remainingBudgetAfterBuy!.toStringAsFixed(0)} ${state.budgetCurrency} remaining after buying.',
                                        'مناسب لميزانيتك! هيتبقى ${report.remainingBudgetAfterBuy!.toStringAsFixed(0)} ${state.budgetCurrency} بعد الشراء.',
                                      ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: report.exceedsBudget
                                      ? Colors.red.shade700
                                      : Colors.green.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ] else ...[
            // Monthly Tray + Compliments Quick Actions
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => state.toggleMonthlyTray(perfume.id),
                    icon: Icon(
                      perfume.inMonthlyTray
                          ? Icons.auto_awesome_rounded
                          : Icons.auto_awesome_outlined,
                      size: 17,
                      color: perfume.inMonthlyTray
                          ? theme.colorScheme.primary
                          : null,
                    ),
                    label: Text(
                      perfume.inMonthlyTray
                          ? strings.t('In Monthly Tray', 'في صينية الشهر')
                          : strings.t('Add to Tray', 'ضعي في الصينية'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      await state.incrementCompliment(perfume.id);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(strings.t(
                              '👏 Compliment logged! (${perfume.complimentsCount + 1} total)',
                              '👏 تم تسجيل إطراء جديد! (الإجمالي ${perfume.complimentsCount + 1})',
                            )),
                          ),
                        );
                      }
                    },
                    icon: const Text('👏', style: TextStyle(fontSize: 15)),
                    label: Text(
                      '${strings.t("Compliment", "إطراء")} (${perfume.complimentsCount})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),

            // Maceration Tracker Card (especially great for Arabic / new bottles!)
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: perfume.macerationStartDate == null
                    ? Row(
                        children: [
                          const Text('⏳', style: TextStyle(fontSize: 22)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.t('Maceration Timer', 'عدّاد التعتيق'),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  strings.t(
                                    'Track weeks since first spray until scent matures',
                                    'تابعي الأسابيع من أول رشّة لحد ما العطر يستقر ويثبت',
                                  ),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () async {
                              await state.startMaceration(perfume.id);
                              await ReminderService.scheduleAfter(
                                id: perfume.id.hashCode.abs() % 50000 + 60000,
                                delay: const Duration(days: 42),
                                title: strings.t(
                                  '⏳ ${perfume.name} Maceration Ready!',
                                  '⏳ عطر ${perfume.name} كمل 6 أسابيع تعتيق!',
                                ),
                                body: strings.t(
                                  'Your bottle reached 6 weeks of maceration — time to test its depth & longevity!',
                                  'العطر كمل 6 أسابيع تعتيق — جربيه دلوقتي وشوفي الفرق في الثبات والفوحان!',
                                ),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(strings.t(
                                      '⏳ Maceration started + 6-week reminder scheduled!',
                                      '⏳ بدأ عدّاد التعتيق وتم ضبط تذكير بعد 6 أسابيع!',
                                    )),
                                  ),
                                );
                              }
                            },
                            child: Text(strings.t('Start', 'ابدأ')),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text('⏳', style: TextStyle(fontSize: 20)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  perfume.macerationDays >= 42
                                      ? strings.t(
                                          'Macerated & Ready! (${perfume.macerationWeeks}w / ${perfume.macerationDays}d)',
                                          'استقر وجاهز! (${perfume.macerationWeeks} أسابيع • ${perfume.macerationDays} يوم)',
                                        )
                                      : strings.t(
                                          'Macerating: Week ${perfume.macerationWeeks + 1} of 6 (${perfume.macerationDays}/42d)',
                                          'بيتعتّق: الأسبوع ${perfume.macerationWeeks + 1} من 6 (${perfume.macerationDays}/42 يوم)',
                                        ),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: perfume.macerationDays >= 42
                                        ? const Color(0xFF4C8C64)
                                        : theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: strings.t('Stop Timer', 'إيقاف العدّاد'),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => state.stopMaceration(perfume.id),
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: (perfume.macerationDays / 42.0).clamp(0.04, 1.0),
                              minHeight: 7,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                              valueColor: AlwaysStoppedAnimation(
                                perfume.macerationDays >= 42
                                    ? const Color(0xFF4C8C64)
                                    : theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            // Bottle Fill Level + Price/Cost-per-wear Card
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          '${strings.t("Bottle Level", "كمية الإزازة")}: ${(perfume.fillLevel * 100).round()}%',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: perfume.fillLevel,
                            min: 0.0,
                            max: 1.0,
                            divisions: 20,
                            onChanged: (v) => state.updateFillLevel(perfume.id, v),
                          ),
                        ),
                      ],
                    ),
                    if (!state.hidePrices &&
                        perfume.price != null &&
                        perfume.price! > 0) ...[
                      const Divider(height: 12),
                      Builder(builder: (_) {
                        final wears = state.wearCountFor(perfume.id);
                        final cpw = wears > 0 ? perfume.price! / wears : null;
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '💰 ${perfume.price!.toStringAsFixed(0)} ${perfume.currency}${perfume.bottleSizeMl != null ? " • ${perfume.bottleSizeMl}ml" : ""}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              cpw != null
                                  ? '${cpw.toStringAsFixed(0)} ${perfume.currency}/${strings.t("wear", "لبسة")}'
                                  : strings.t('$wears wears', '$wears مرات لبس'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Main Accords (Fragrantica style)
          if (perfume.accords.isNotEmpty) ...[
            _SectionHeader(title: strings.mainAccords),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AccordBars(accords: perfume.accords),
              ),
            ),
            const SizedBox(height: 22),
          ],

          // Fragrance Pyramid
          _SectionHeader(title: strings.fragrancePyramid),
          const SizedBox(height: 10),
          NotesPyramid(
            topNotes: perfume.topNotes,
            heartNotes: perfume.heartNotes,
            baseNotes: perfume.baseNotes,
            strings: strings,
            onNoteTap: (note) {
              state.setNoteFilter(note);
              Navigator.pop(context);
            },
          ),

          const SizedBox(height: 22),

          // Season & Time of Day + Longevity & Sillage
          _SectionHeader(title: strings.seasonAndTime),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SeasonMeter(
                          label: strings.spring,
                          value: perfume.seasons.spring,
                          icon: Icons.local_florist_outlined,
                          color: const Color(0xFF7EA874),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SeasonMeter(
                          label: strings.summer,
                          value: perfume.seasons.summer,
                          icon: Icons.wb_sunny_outlined,
                          color: const Color(0xFFE5A93C),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _SeasonMeter(
                          label: strings.fall,
                          value: perfume.seasons.fall,
                          icon: Icons.eco_outlined,
                          color: const Color(0xFFC9733B),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SeasonMeter(
                          label: strings.winter,
                          value: perfume.seasons.winter,
                          icon: Icons.ac_unit_rounded,
                          color: const Color(0xFF6B8EB8),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 26),
                  Row(
                    children: [
                      Expanded(
                        child: _SeasonMeter(
                          label: strings.day,
                          value: perfume.dayScore,
                          icon: Icons.light_mode_outlined,
                          color: const Color(0xFFD9A441),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SeasonMeter(
                          label: strings.night,
                          value: perfume.nightScore,
                          icon: Icons.nightlight_outlined,
                          color: const Color(0xFF7B679E),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Performance (Longevity & Sillage)
          _SectionHeader(title: strings.performance),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _PerformanceRow(
                    label: strings.longevity,
                    score: perfume.longevity,
                    valueText: _longevityLabel(perfume.longevity, strings),
                  ),
                  const SizedBox(height: 12),
                  _PerformanceRow(
                    label: strings.sillage,
                    score: perfume.sillage,
                    valueText: _sillageLabel(perfume.sillage, strings),
                  ),
                ],
              ),
            ),
          ),

          if (perfume.notesMemo.trim().isNotEmpty) ...[
            const SizedBox(height: 22),
            _SectionHeader(title: strings.personalNotes),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(perfume.notesMemo),
              ),
            ),
          ],

          const SizedBox(height: 26),

          // SMART LAYERING MATCHES FROM WARDROBE
          _SectionHeader(
            title: strings.layeringMatches,
            subtitle: strings.layeringMatchesSub,
          ),
          const SizedBox(height: 12),
          if (layeringRecs.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Text(
                  strings.needMoreForLayering,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            )
          else
            ...layeringRecs.map((rec) {
              final partner = rec.firstSpray.id == perfume.id
                  ? rec.secondSpray
                  : rec.firstSpray;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _LayeringMatchCard(
                  rec: rec,
                  partner: partner,
                  strings: strings,
                  isArabic: state.isArabic,
                  onOpenPartner: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            PerfumeDetailScreen(perfumeId: partner.id),
                      ),
                    );
                  },
                  onSaveCombo: () => showSaveComboDialog(
                    context: context,
                    basePerfume: rec.firstSpray,
                    topPerfume: rec.secondSpray,
                    defaultOccasion: rec.bestOccasion(state.isArabic),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  String _longevityLabel(double v, AppStrings s) {
    if (v >= 4.5) return s.t('Eternal (10h+)', 'ثابت جداً (+10 ساعات)');
    if (v >= 3.8) return s.t('Long Lasting (7–9h)', 'طويل (7–9 ساعات)');
    if (v >= 2.8) return s.t('Moderate (4–6h)', 'متوسط (4–6 ساعات)');
    return s.t('Light (2–3h)', 'خفيف (2–3 ساعات)');
  }

  String _sillageLabel(double v, AppStrings s) {
    if (v >= 4.5) return s.t('Enormous', 'فواح جداً');
    if (v >= 3.6) return s.t('Strong', 'قوي');
    if (v >= 2.6) return s.t('Moderate', 'متوسط');
    return s.t('Intimate', 'ناعم وقريب');
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _SectionHeader({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _SeasonMeter extends StatelessWidget {
  final String label;
  final double value;
  final IconData icon;
  final Color color;

  const _SeasonMeter({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              '${(value * 100).round()}%',
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value.clamp(0.05, 1.0),
            minHeight: 6,
            backgroundColor: color.withValues(alpha: 0.16),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _PerformanceRow extends StatelessWidget {
  final String label;
  final double score;
  final String valueText;

  const _PerformanceRow({
    required this.label,
    required this.score,
    required this.valueText,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              valueText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (score / 5.0).clamp(0.1, 1.0),
            minHeight: 7,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(theme.colorScheme.primary),
          ),
        ),
      ],
    );
  }
}

class _LayeringMatchCard extends StatelessWidget {
  final LayeringRecommendation rec;
  final Perfume partner;
  final AppStrings strings;
  final bool isArabic;
  final VoidCallback onOpenPartner;
  final VoidCallback onSaveCombo;

  const _LayeringMatchCard({
    required this.rec,
    required this.partner,
    required this.strings,
    required this.isArabic,
    required this.onOpenPartner,
    required this.onSaveCombo,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onOpenPartner,
                  child: PerfumeBottleArt(
                    perfume: partner,
                    width: 54,
                    height: 70,
                    borderRadius: 12,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        partner.brand.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      InkWell(
                        onTap: onOpenPartner,
                        child: Text(
                          partner.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rec.harmonyTag(isArabic),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.roseBronze,
                          fontWeight: FontWeight.w700,
                        ),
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
                    color: theme.colorScheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${rec.compatibilityScore}%',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        strings.matchScore,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              rec.reason(isArabic),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${strings.sprayOrder}:  1️⃣ ${rec.firstSpray.name}  →  2️⃣ ${rec.secondSpray.name}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rec.sprayTip(isArabic),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_available_outlined,
                        size: 15,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          rec.bestOccasion(isArabic),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: strings.t('Share Combo Card', 'مشاركة كارت الكومبو'),
                  onPressed: () => showShareComboCard(
                    context: context,
                    firstSpray: rec.firstSpray,
                    secondSpray: rec.secondSpray,
                    compatibilityScore: rec.compatibilityScore,
                    harmonyTag: rec.harmonyTag(isArabic),
                    occasion: rec.bestOccasion(isArabic),
                  ),
                  icon: const Icon(Icons.share_outlined, size: 19),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onSaveCombo,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                  label: Text(
                    strings.saveCombo,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
