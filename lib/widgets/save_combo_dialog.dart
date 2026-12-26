import 'package:flutter/material.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Future<void> showSaveComboDialog({
  required BuildContext context,
  required Perfume basePerfume,
  required Perfume topPerfume,
  String defaultOccasion = '',
}) async {
  final state = AppStateScope.of(context);
  final strings = state.strings;
  double rating = 5.0;
  final noteController = TextEditingController();
  final occasionController = TextEditingController(text: defaultOccasion);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 8,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.t('Save & Rate Combo', 'حفظ وتقييم الكومبو'),
                    style: Theme.of(ctx).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '1️⃣ ${basePerfume.name}  +  2️⃣ ${topPerfume.name}',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    strings.yourRating,
                    style: Theme.of(ctx).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: List.generate(5, (index) {
                      final star = index + 1;
                      return IconButton(
                        constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
                        padding: EdgeInsets.zero,
                        onPressed: () => setModalState(() => rating = star.toDouble()),
                        icon: Icon(
                          star <= rating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppColors.gold,
                          size: 32,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: occasionController,
                    decoration: InputDecoration(
                      labelText: strings.t('Best Occasion', 'أفضل مناسبة'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: strings.personalNotes,
                      hintText: strings.comboNoteHint,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: FilledButton.icon(
                      onPressed: () async {
                        await state.saveCombo(
                          basePerfumeId: basePerfume.id,
                          topPerfumeId: topPerfume.id,
                          rating: rating,
                          userNote: noteController.text,
                          occasion: occasionController.text,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(strings.comboSaved)),
                          );
                        }
                      },
                      icon: const Icon(Icons.bookmark_added_rounded),
                      label: Text(strings.save),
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
