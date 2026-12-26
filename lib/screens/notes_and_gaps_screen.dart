import 'package:flutter/material.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../state/app_state.dart';
import '../widgets/note_info_sheet.dart';
import '../widgets/perfume_bottle_art.dart';
import 'perfume_detail_screen.dart';

class NotesAndGapsScreen extends StatefulWidget {
  final int initialTab;

  const NotesAndGapsScreen({super.key, this.initialTab = 0});

  @override
  State<NotesAndGapsScreen> createState() => _NotesAndGapsScreenState();
}

class _NotesAndGapsScreenState extends State<NotesAndGapsScreen> {
  String _noteSearch = '';
  String? _selectedNote;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final byNote = state.perfumesByNote;
    final gaps = state.analyzeWardrobeGaps();

    final filteredNotes = byNote.keys.where((rawNote) {
      if (_noteSearch.trim().isEmpty) return true;
      return ScentTranslator.matchesNoteOrAccord(
        rawNote,
        _noteSearch.trim().toLowerCase(),
      );
    }).toList();

    final selectedPerfumes = _selectedNote != null
        ? (byNote[_selectedNote!] ?? const <Perfume>[])
        : const <Perfume>[];

    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.t('Notes & Wardrobe Gaps', 'النوتات وفجوات الخزانة')),
          bottom: TabBar(
            tabs: [
              Tab(
                text: '${strings.t("Browse by Note", "استكشاف بالنوتة")} (${byNote.length})',
              ),
              Tab(
                text: strings.t('What\'s Missing?', 'إيه ناقص خزانتك؟'),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: BROWSE BY NOTE
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              children: [
                TextField(
                  onChanged: (v) => setState(() => _noteSearch = v),
                  decoration: InputDecoration(
                    hintText: strings.t(
                      'Filter notes (e.g. Vanilla, Rose, Oud)...',
                      'ابحثي عن نوتة (زي فانيليا، ورد، عود)...',
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                if (byNote.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        strings.t(
                          'Add perfumes with notes to explore your wardrobe by ingredient!',
                          'ضيفي عطور بالنوتات بتاعتها عشان تستكشفي خزانتك حسب كل نوتة!',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: filteredNotes.map((rawNote) {
                      final count = byNote[rawNote]!.length;
                      final selected = _selectedNote == rawNote;
                      final display = ScentTranslator.note(rawNote, state.isArabic);
                      return ChoiceChip(
                        selected: selected,
                        label: Text('$display ($count)'),
                        onSelected: (_) => setState(() {
                          _selectedNote = selected ? null : rawNote;
                        }),
                      );
                    }).toList(),
                  ),
                  if (_selectedNote != null) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.t(
                              'Perfumes containing "${ScentTranslator.note(_selectedNote!, false)}" (${selectedPerfumes.length})',
                              'عطورك اللي فيها "${ScentTranslator.note(_selectedNote!, true)}" (${selectedPerfumes.length})',
                            ),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => showNoteInfoSheet(
                            context: context,
                            rawNote: _selectedNote!,
                          ),
                          icon: const Icon(Icons.info_outline_rounded, size: 17),
                          label: Text(strings.t('Guide', 'شرح النوتة')),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...selectedPerfumes.map((p) => Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: PerfumeBottleArt(
                              perfume: p,
                              width: 42,
                              height: 54,
                              borderRadius: 10,
                            ),
                            title: Text(
                              p.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${p.brand} • ${ScentTranslator.accord(p.primaryAccord, state.isArabic)}',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PerfumeDetailScreen(perfumeId: p.id),
                              ),
                            ),
                          ),
                        )),
                  ],
                ],
              ],
            ),

            // TAB 2: WARDROBE GAPS
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
              children: [
                if (gaps.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        strings.t(
                          'Add perfumes to your wardrobe to see strengths and missing scent gaps!',
                          'ضيفي عطور في خزانتك عشان نحلّل نقاط القوة والفجوات اللي ناقصاك!',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...gaps.map((g) {
                    final accent = g.isStrength
                        ? const Color(0xFF4C8C64)
                        : const Color(0xFFC9733B);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(g.emoji, style: const TextStyle(fontSize: 22)),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    g.title(state.isArabic),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    g.isStrength
                                        ? strings.t('Strength', 'نقطة قوة')
                                        : strings.t('Gap', 'ناقصك'),
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              g.desc(state.isArabic),
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '💡 ${g.suggestion(state.isArabic)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
