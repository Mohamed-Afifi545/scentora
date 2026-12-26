import 'package:flutter/material.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';

class CategoriesScreen extends StatelessWidget {
  final ValueChanged<String> onSelectCategory;

  const CategoriesScreen({super.key, required this.onSelectCategory});

  String _emojiForKey(String key) {
    switch (key) {
      case 'briefcase':
        return '💼';
      case 'moon':
        return '🌙';
      case 'sun':
        return '☀️';
      case 'crown':
        return '👑';
      case 'droplet':
        return '💧';
      case 'flame':
        return '🔥';
      case 'heart':
        return '💖';
      default:
        return '✨';
    }
  }

  IconData _iconForKey(String key) {
    switch (key) {
      case 'briefcase':
        return Icons.work_outline_rounded;
      case 'moon':
        return Icons.nightlight_outlined;
      case 'sun':
        return Icons.wb_sunny_outlined;
      case 'crown':
        return Icons.workspace_premium_outlined;
      case 'droplet':
        return Icons.water_drop_outlined;
      case 'flame':
        return Icons.local_fire_department_outlined;
      case 'heart':
        return Icons.favorite_border_rounded;
      default:
        return Icons.auto_awesome_outlined;
    }
  }

  Future<void> _showCategoryDialog(
    BuildContext context,
    AppState state, {
    PerfumeCategory? existing,
  }) async {
    final strings = state.strings;
    final enCtrl = TextEditingController(text: existing?.nameEn ?? '');
    final arCtrl = TextEditingController(text: existing?.nameAr ?? '');
    final descCtrl = TextEditingController(
      text: state.isArabic
          ? (existing?.descriptionAr ?? '')
          : (existing?.descriptionEn ?? ''),
    );
    String iconKey = existing?.iconKey ?? 'sparkles';
    int colorVal = existing?.colorValue ?? 0xFFB8924A;

    const palette = [
      0xFFB8924A,
      0xFF6E8B74,
      0xFF9E4B6C,
      0xFF5FA2B8,
      0xFFA85B3B,
      0xFF7B679E,
      0xFFD49A4A,
    ];
    const icons = [
      'sparkles',
      'briefcase',
      'moon',
      'sun',
      'crown',
      'droplet',
      'flame',
      'heart',
    ];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 8,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existing == null ? strings.createCategory : strings.editCategory,
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: enCtrl,
                decoration: InputDecoration(labelText: strings.categoryNameEn),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: arCtrl,
                decoration: InputDecoration(labelText: strings.categoryNameAr),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: InputDecoration(labelText: strings.categoryDesc),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: icons.map((k) {
                  final selected = iconKey == k;
                  return ChoiceChip(
                    label: Icon(_iconForKey(k), size: 18),
                    selected: selected,
                    onSelected: (_) => setModal(() => iconKey = k),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                children: palette.map((c) {
                  final selected = colorVal == c;
                  return GestureDetector(
                    onTap: () => setModal(() => colorVal = c),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: Theme.of(ctx).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    if (enCtrl.text.trim().isEmpty && arCtrl.text.trim().isEmpty) {
                      return;
                    }
                    final nameEn = enCtrl.text.trim().isEmpty
                        ? arCtrl.text.trim()
                        : enCtrl.text.trim();
                    final nameAr = arCtrl.text.trim().isEmpty
                        ? nameEn
                        : arCtrl.text.trim();
                    if (existing == null) {
                      await state.addCategory(
                        nameEn: nameEn,
                        nameAr: nameAr,
                        descriptionEn: descCtrl.text.trim(),
                        descriptionAr: descCtrl.text.trim(),
                        iconKey: iconKey,
                        colorValue: colorVal,
                      );
                    } else {
                      await state.updateCategory(
                        existing.copyWith(
                          nameEn: nameEn,
                          nameAr: nameAr,
                          descriptionEn: state.isArabic
                              ? existing.descriptionEn
                              : descCtrl.text.trim(),
                          descriptionAr: state.isArabic
                              ? descCtrl.text.trim()
                              : existing.descriptionAr,
                          iconKey: iconKey,
                          colorValue: colorVal,
                        ),
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(strings.save),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(strings.categoriesTitle, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 2),
                  Text(strings.categoriesSubtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () => _showCategoryDialog(context, state),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(strings.createCategory),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...state.categories.map((cat) {
          final count = state.countPerfumesInCategory(cat.id);
          final color = Color(cat.colorValue);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => onSelectCategory(cat.id),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        alignment: Alignment.center,
                        child: state.isBoutiqueStyle
                            ? Text(
                                _emojiForKey(cat.iconKey),
                                style: const TextStyle(fontSize: 22),
                              )
                            : Icon(_iconForKey(cat.iconKey), color: color),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cat.label(state.isArabic),
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (cat.description(state.isArabic).isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                cat.description(state.isArabic),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              strings.scentsCount(count),
                              style: TextStyle(
                                color: color,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            iconSize: 18,
                            onSelected: (val) async {
                              if (val == 'edit') {
                                await _showCategoryDialog(
                                  context,
                                  state,
                                  existing: cat,
                                );
                              } else if (val == 'delete') {
                                await state.deleteCategory(cat.id);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(strings.editCategory),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(strings.delete),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
