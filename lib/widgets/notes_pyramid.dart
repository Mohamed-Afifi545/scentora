import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../l10n/scent_translator.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'note_info_sheet.dart';

class NotesPyramid extends StatelessWidget {
  final List<String> topNotes;
  final List<String> heartNotes;
  final List<String> baseNotes;
  final AppStrings strings;
  final ValueChanged<String>? onNoteTap;

  const NotesPyramid({
    super.key,
    required this.topNotes,
    required this.heartNotes,
    required this.baseNotes,
    required this.strings,
    this.onNoteTap,
  });

  @override
  Widget build(BuildContext context) {
    final isBoutique = AppStateScope.of(context).isBoutiqueStyle;
    return Column(
      children: [
        _PyramidTier(
          title: strings.topNotes,
          icon: Icons.wb_sunny_outlined,
          emoji: '☀️',
          useEmoji: isBoutique,
          notes: topNotes,
          accent: const Color(0xFFD9A441),
          onNoteTap: onNoteTap,
        ),
        const SizedBox(height: 12),
        _PyramidTier(
          title: strings.heartNotes,
          icon: Icons.favorite_border_rounded,
          emoji: '🌸',
          useEmoji: isBoutique,
          notes: heartNotes,
          accent: const Color(0xFFC56C7E),
          onNoteTap: onNoteTap,
        ),
        const SizedBox(height: 12),
        _PyramidTier(
          title: strings.baseNotes,
          icon: Icons.forest_outlined,
          emoji: '🪵',
          useEmoji: isBoutique,
          notes: baseNotes,
          accent: const Color(0xFF8A5E3B),
          onNoteTap: onNoteTap,
        ),
      ],
    );
  }
}

class _PyramidTier extends StatelessWidget {
  final String title;
  final IconData icon;
  final String emoji;
  final bool useEmoji;
  final List<String> notes;
  final Color accent;
  final ValueChanged<String>? onNoteTap;

  const _PyramidTier({
    required this.title,
    required this.icon,
    required this.emoji,
    required this.useEmoji,
    required this.notes,
    required this.accent,
    this.onNoteTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (useEmoji)
                Text(emoji, style: const TextStyle(fontSize: 16))
              else
                Icon(icon, size: 17, color: accent),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (notes.isEmpty)
            Text(
              '—',
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: notes.map((note) {
                return InkWell(
                  onTap: () => showNoteInfoSheet(
                    context: context,
                    rawNote: note,
                    onFilterByNote:
                        onNoteTap != null ? () => onNoteTap!(note) : null,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: theme.colorScheme.outline.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          ScentTranslator.note(
                            note,
                            AppStateScope.of(context).isArabic,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: accent.withValues(alpha: 0.75),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}
