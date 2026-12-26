import 'package:flutter/material.dart';
import '../l10n/note_guide_data.dart';
import '../l10n/scent_translator.dart';
import '../state/app_state.dart';

Future<void> showNoteInfoSheet({
  required BuildContext context,
  required String rawNote,
  VoidCallback? onFilterByNote,
}) async {
  final state = AppStateScope.of(context);
  final strings = state.strings;
  final isArabic = state.isArabic;
  final info = NoteGuideData.lookup(rawNote);
  final arName = ScentTranslator.note(rawNote, true);
  final displayTitle = isArabic ? arName : rawNote;
  final subTitle = isArabic ? rawNote : (arName != rawNote ? arName : '');

  final matchingCount = state.ownedPerfumes
      .where((p) => p.allNotes.any(
            (n) => n.toLowerCase().trim() == rawNote.toLowerCase().trim(),
          ))
      .length;

  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Text(info.emoji, style: const TextStyle(fontSize: 26)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayTitle,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (subTitle.isNotEmpty)
                        Text(subTitle, style: theme.textTheme.bodySmall),
                    ],
                  ),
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
                    info.family(isArabic),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              strings.t('👃 What it smells like', '👃 ريحتها عاملة إزاي'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              info.smell(isArabic),
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 14),
            Text(
              strings.t('✨ Best Layering Partners', '✨ تليق لايرنج مع'),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                info.pairs(isArabic),
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onFilterByNote != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onFilterByNote();
                  },
                  icon: const Icon(Icons.filter_alt_outlined, size: 18),
                  label: Text(
                    strings.t(
                      'Show My Perfumes with This Note ($matchingCount)',
                      'اعرض عطوري اللي فيها النوتة دي ($matchingCount)',
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
