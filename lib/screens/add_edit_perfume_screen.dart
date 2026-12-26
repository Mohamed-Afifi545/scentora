import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/seed_data.dart';
import '../l10n/scent_translator.dart';
import '../models/perfume.dart';
import '../services/ai_perfume_service.dart';
import '../services/offline_catalog_service.dart';
import '../services/perfume_parser.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/platform_image_stub.dart'
    if (dart.library.io) '../widgets/platform_image_io.dart' as platform_img;
import 'fragrantica_browser_screen.dart';

class AddEditPerfumeScreen extends StatefulWidget {
  final Perfume? existingPerfume;

  const AddEditPerfumeScreen({super.key, this.existingPerfume});

  @override
  State<AddEditPerfumeScreen> createState() => _AddEditPerfumeScreenState();
}

class _AddEditPerfumeScreenState extends State<AddEditPerfumeScreen> {
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _sizeCtrl = TextEditingController();
  final _quickSearchCtrl = TextEditingController();

  final _topNoteCtrl = TextEditingController();
  final _heartNoteCtrl = TextEditingController();
  final _baseNoteCtrl = TextEditingController();

  String _concentration = 'EDP';
  String _productType = 'Perfume';
  String _currency = 'EGP';
  double _fillLevel = 1.0;
  bool _isWishlist = false;
  bool _inMonthlyTray = false;
  DateTime? _macerationStartDate;
  String? _imagePath;
  List<String> _topNotes = [];
  List<String> _heartNotes = [];
  List<String> _baseNotes = [];
  List<AccordItem> _accords = [
    const AccordItem(name: 'Amber', intensity: 0.9),
    const AccordItem(name: 'Vanilla', intensity: 0.75),
  ];
  List<String> _selectedCategoryIds = [];
  SeasonSuitability _seasons = const SeasonSuitability(
    spring: 0.6,
    summer: 0.5,
    fall: 0.7,
    winter: 0.6,
  );
  double _dayScore = 0.6;
  double _nightScore = 0.6;
  double _longevity = 3.8;
  double _sillage = 3.5;

  String _quickQuery = '';
  bool _isAiLoading = false;
  bool _isSearchingOffline = false;
  List<Perfume> _aiCandidates = [];
  List<OfflineCatalogEntry> _offlineMatches = [];
  bool get _isEditing => widget.existingPerfume != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingPerfume;
    if (p != null) {
      _nameCtrl.text = p.name;
      _brandCtrl.text = p.brand;
      _urlCtrl.text = p.fragranticaUrl;
      _memoCtrl.text = p.notesMemo;
      _concentration = p.concentration;
      _productType = p.productType;
      _currency = p.currency;
      _fillLevel = p.fillLevel;
      _isWishlist = p.isWishlist;
      _inMonthlyTray = p.inMonthlyTray;
      _macerationStartDate = p.macerationStartDate;
      if (p.price != null) _priceCtrl.text = p.price!.toStringAsFixed(0);
      if (p.bottleSizeMl != null) _sizeCtrl.text = p.bottleSizeMl.toString();
      _imagePath = p.imagePath;
      _topNotes = [...p.topNotes];
      _heartNotes = [...p.heartNotes];
      _baseNotes = [...p.baseNotes];
      _accords = p.accords.isNotEmpty ? [...p.accords] : [..._accords];
      _selectedCategoryIds = [...p.categoryIds];
      _seasons = p.seasons;
      _dayScore = p.dayScore;
      _nightScore = p.nightScore;
      _longevity = p.longevity;
      _sillage = p.sillage;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _urlCtrl.dispose();
    _memoCtrl.dispose();
    _priceCtrl.dispose();
    _sizeCtrl.dispose();
    _quickSearchCtrl.dispose();
    _topNoteCtrl.dispose();
    _heartNoteCtrl.dispose();
    _baseNoteCtrl.dispose();
    super.dispose();
  }

  void _applyQuickFill(Perfume preset) {
    setState(() {
      _aiCandidates = [];
      _offlineMatches = [];
      _nameCtrl.text = preset.name;
      _brandCtrl.text = preset.brand;
      _concentration = preset.concentration;
      _urlCtrl.text = preset.fragranticaUrl;
      _topNotes = [...preset.topNotes];
      _heartNotes = [...preset.heartNotes];
      _baseNotes = [...preset.baseNotes];
      _accords = [...preset.accords];
      _selectedCategoryIds = [...preset.categoryIds];
      _seasons = preset.seasons;
      _dayScore = preset.dayScore;
      _nightScore = preset.nightScore;
      _longevity = preset.longevity;
      _sillage = preset.sillage;
      if (preset.imagePath != null && preset.imagePath!.isNotEmpty) {
        _imagePath = preset.imagePath;
      }
      _quickQuery = '';
      _quickSearchCtrl.clear();
    });
    final strings = AppStateScope.of(context).strings;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(strings.quickFillApplied)),
    );
  }

  Future<bool> _ensureGeminiKey(AppState state) async {
    if (state.geminiApiKey.isNotEmpty) return true;
    final strings = state.strings;
    final keyCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.t('Enable AI Auto-Fill', 'تفعيل التعبئة بالذكاء الاصطناعي')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.t(
                'Enter your free Google Gemini API key (from aistudio.google.com/apikey) once to look up any perfume or scan bottle photos.',
                'اكتبي مفتاح Google Gemini API المجاني مرة واحدة عشان الأبلكيشن يجيب نوتس أي عطر أو يتعرف على صور الإزازات تلقائياً.',
              ),
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Gemini API Key',
                hintText: 'AIza...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () async {
              if (keyCtrl.text.trim().isEmpty) return;
              await state.setGeminiApiKey(keyCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: Text(strings.save),
          ),
        ],
      ),
    );
    return saved == true;
  }

  Future<void> _runAiAutofill() async {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final query = _quickSearchCtrl.text.trim().isNotEmpty
        ? _quickSearchCtrl.text.trim()
        : '${_brandCtrl.text.trim()} ${_nameCtrl.text.trim()}'.trim();

    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.t(
            'Type a perfume name first!',
            'اكتبي اسم العطر الأول!',
          )),
        ),
      );
      return;
    }

    if (!await _ensureGeminiKey(state) || !mounted) return;

    setState(() {
      _isAiLoading = true;
      _aiCandidates = [];
    });
    try {
      final matches = await AiPerfumeService.searchPerfumes(
        query: query,
        apiKey: state.geminiApiKey,
        categories: state.categories,
        tavilyApiKey: state.tavilyApiKey,
      );
      if (!mounted) return;
      // Always display AI options in the list so the user chooses which perfume to pick
      setState(() {
        _offlineMatches = [];
        _aiCandidates = matches;
      });
      if (matches.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.t(
              'No AI matches found. Try Browse Fragrantica!',
              'مفيش نتائج من AI — جربي تصفح فراغرانتيكا!',
            )),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI Auto-Fill error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  void _applyParsedDraft(ParsedPerfumeDraft d) {
    setState(() {
      if (d.name.isNotEmpty) _nameCtrl.text = d.name;
      if (d.brand.isNotEmpty) _brandCtrl.text = d.brand;
      if (d.concentration.isNotEmpty) _concentration = d.concentration;
      if (d.url.isNotEmpty) _urlCtrl.text = d.url;
      if (d.topNotes.isNotEmpty) _topNotes = [...d.topNotes];
      if (d.heartNotes.isNotEmpty) _heartNotes = [...d.heartNotes];
      if (d.baseNotes.isNotEmpty) _baseNotes = [...d.baseNotes];
      if (d.accords.isNotEmpty) _accords = [...d.accords];
      if (d.seasons != null) _seasons = d.seasons!;
      if (d.dayScore != null) _dayScore = d.dayScore!;
      if (d.nightScore != null) _nightScore = d.nightScore!;
      if (d.longevity != null) _longevity = d.longevity!;
      if (d.sillage != null) _sillage = d.sillage!;
      if (_selectedCategoryIds.isEmpty && d.suggestedCategoryIds.isNotEmpty) {
        _selectedCategoryIds = [...d.suggestedCategoryIds];
      }
    });
  }

  Future<void> _showSmartPasteDialog({String prefillUrl = '', String notice = ''}) async {
    final strings = AppStateScope.of(context).strings;
    final pasteCtrl = TextEditingController();
    final query = _quickSearchCtrl.text.trim().isNotEmpty
        ? _quickSearchCtrl.text.trim()
        : _nameCtrl.text.trim();
    final searchUrl = prefillUrl.isNotEmpty
        ? prefillUrl
        : 'https://www.fragrantica.com/search/?query=${Uri.encodeComponent(query.isEmpty ? "perfume" : query)}';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 6,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.t('Smart Paste (Full Page or Notes)', 'لصق صفحة العطر أو النوتس (مجاناً)'),
                style: Theme.of(ctx).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              if (notice.isNotEmpty) ...[
                Text(
                  notice,
                  style: TextStyle(
                    color: Theme.of(ctx).colorScheme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                strings.t(
                  'Copy the perfume page or notes (English or Arabic) from Fragrantica / Parfumo, then tap "Paste from Clipboard" below!',
                  'انسخي صفحة العطر أو النوتس (إنجليزي أو عربي) من فراغرانتيكا أو بارفومو، واضغطي على "لصق من الحافظة" تحت!',
                ),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final uri = Uri.tryParse(searchUrl);
                        if (uri != null) {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                        }
                      },
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: Text(strings.t('Open Fragrantica', 'افتحي فراغرانتيكا')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final clip = await Clipboard.getData(Clipboard.kTextPlain);
                        final txt = clip?.text?.trim() ?? '';
                        if (txt.isNotEmpty) {
                          pasteCtrl.text = txt;
                        } else if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(strings.t(
                                'Clipboard is empty — copy text first!',
                                'الحافظة فاضية — انسخي النص الأول!',
                              )),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.content_paste_go_rounded, size: 17),
                      label: Text(strings.t('Paste Clipboard', 'لصق من الحافظة')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pasteCtrl,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: strings.t(
                    'Paste perfume page or notes here (e.g. Top notes are...; middle notes are...; base notes are...)',
                    'الصقي هنا نص صفحة العطر أو النوتس (مثلاً Top notes are... أو إفتتاحية العطر...)',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(strings.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        final raw = pasteCtrl.text.trim();
                        if (raw.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(strings.t(
                                'Paste some text first!',
                                'الصقي النص الأول!',
                              )),
                            ),
                          );
                          return;
                        }
                        final parsed = PerfumeParser.parseFromText(
                          raw,
                          url: prefillUrl,
                        );
                        _applyParsedDraft(parsed);
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(strings.t(
                              '✨ Extracted ${parsed.totalNotesCount} notes & ${parsed.accords.length} accords!',
                              '✨ تم استخراج ${parsed.totalNotesCount} نوتة و ${parsed.accords.length} أكورد بنجاح!',
                            )),
                          ),
                        );
                      },
                      icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                      label: Text(strings.t('Extract Details', 'استخراج البيانات')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showImportUrlDialog() async {
    final strings = AppStateScope.of(context).strings;
    final urlCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.t('Import from URL', 'استيراد من لينك')),
        content: TextField(
          controller: urlCtrl,
          decoration: const InputDecoration(
            labelText: 'Perfume URL',
            hintText: 'https://www.parfumo.com/... or fragrantica.com/...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () async {
              final target = urlCtrl.text.trim();
              if (target.isEmpty) return;
              Navigator.pop(ctx);
              setState(() => _isAiLoading = true);
              try {
                final parsed = await PerfumeParser.fetchAndParseUrl(target);
                if (!mounted) return;
                if (parsed == null) {
                  _applyParsedDraft(PerfumeParser.parseFromText('', url: target));
                  await _showSmartPasteDialog(
                    prefillUrl: target,
                    notice: strings.t(
                      'This site uses anti-bot protection. Copy the page text from your browser and paste it below!',
                      'الموقع عليه حماية ضد السحب التلقائي. انسخي النص من المتصفح والصقيه تحت!',
                    ),
                  );
                } else {
                  _applyParsedDraft(parsed);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('URL import error: $e')),
                  );
                }
              } finally {
                if (mounted) setState(() => _isAiLoading = false);
              }
            },
            child: Text(strings.t('Import', 'استيراد')),
          ),
        ],
      ),
    );
  }

  Future<void> _onOfflineQueryChanged(String value) async {
    final useOffline = AppStateScope.of(context).useOfflineDatabase;
    setState(() => _quickQuery = value);
    if (!useOffline || value.trim().length < 2) {
      setState(() {
        _offlineMatches = [];
        _isSearchingOffline = false;
      });
      return;
    }
    setState(() => _isSearchingOffline = true);
    final results = await OfflineCatalogService.search(value, limit: 20);
    if (mounted && _quickQuery == value) {
      setState(() {
        _offlineMatches = results;
        _isSearchingOffline = false;
      });
    }
  }

  Future<void> _openFragranticaBrowser() async {
    final imported = await Navigator.push<Perfume>(
      context,
      MaterialPageRoute(
        builder: (_) => FragranticaBrowserScreen(
          initialQuery: _quickSearchCtrl.text.trim().isNotEmpty
              ? _quickSearchCtrl.text.trim()
              : _nameCtrl.text.trim(),
        ),
      ),
    );
    if (imported != null && mounted) {
      _applyQuickFill(imported);
    }
  }

  Future<void> _runBottleScan(ImageSource source) async {
    final state = AppStateScope.of(context);
    if (!await _ensureGeminiKey(state) || !mounted) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);
    if (picked == null || !mounted) return;

    setState(() {
      _imagePath = picked.path;
      _isAiLoading = true;
      _aiCandidates = [];
    });

    try {
      final bytes = await picked.readAsBytes();
      final matches = await AiPerfumeService.identifyFromPhotoBytes(
        bytes: bytes,
        filename: picked.name,
        apiKey: state.geminiApiKey,
        categories: state.categories,
      );
      if (!mounted) return;
      if (matches.length == 1) {
        _applyQuickFill(matches.first);
      } else {
        setState(() => _aiCandidates = matches);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bottle scan error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isAiLoading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);
    if (picked != null) {
      setState(() => _imagePath = picked.path);
    }
  }

  void _addNote(List<String> targetList, TextEditingController ctrl) {
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    final parts = text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty);
    setState(() {
      for (final part in parts) {
        if (!targetList.any((n) => n.toLowerCase() == part.toLowerCase())) {
          targetList.add(part);
        }
      }
      ctrl.clear();
    });
  }

  Future<void> _showAddAccordDialog() async {
    String selectedAccord = SeedData.commonAccords.firstWhere(
      (a) => !_accords.any((ex) => ex.name.toLowerCase() == a.toLowerCase()),
      orElse: () => SeedData.commonAccords.first,
    );
    double intensity = 0.75;

    final appState = AppStateScope.of(context);
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(appState.strings.addAccord),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedAccord,
                items: SeedData.commonAccords
                    .map((a) => DropdownMenuItem(
                          value: a,
                          child: Text(ScentTranslator.accord(a, appState.isArabic)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlg(() => selectedAccord = v);
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(appState.strings.t('Intensity', 'القوة / الوضوح')),
                  Text('${(intensity * 100).round()}%'),
                ],
              ),
              Slider(
                value: intensity,
                min: 0.2,
                max: 1.0,
                onChanged: (v) => setDlg(() => intensity = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(AppStateScope.of(context).strings.cancel),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  _accords.removeWhere(
                    (a) => a.name.toLowerCase() == selectedAccord.toLowerCase(),
                  );
                  _accords.add(
                    AccordItem(name: selectedAccord, intensity: intensity),
                  );
                });
                Navigator.pop(ctx);
              },
              child: Text(AppStateScope.of(context).strings.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showInlineNewCategoryDialog(AppState state) async {
    final enCtrl = TextEditingController();
    final arCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(state.strings.createCategory),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: enCtrl,
              decoration: InputDecoration(
                labelText: state.strings.categoryNameEn,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: arCtrl,
              decoration: InputDecoration(
                labelText: state.strings.categoryNameAr,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(state.strings.cancel),
          ),
          FilledButton(
            onPressed: () async {
              if (enCtrl.text.trim().isEmpty && arCtrl.text.trim().isEmpty) return;
              final cat = await state.addCategory(
                nameEn: enCtrl.text.trim().isEmpty
                    ? arCtrl.text.trim()
                    : enCtrl.text.trim(),
                nameAr: arCtrl.text.trim(),
              );
              setState(() => _selectedCategoryIds.add(cat.id));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(state.strings.save),
          ),
        ],
      ),
    );
  }

  Future<void> _savePerfume() async {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    if (_nameCtrl.text.trim().isEmpty || _brandCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.requiredFields)),
      );
      return;
    }

    final parsedPrice = double.tryParse(_priceCtrl.text.trim());
    final parsedSize = int.tryParse(_sizeCtrl.text.trim());

    final perfume = Perfume(
      id: widget.existingPerfume?.id ?? '',
      name: _nameCtrl.text.trim(),
      brand: _brandCtrl.text.trim(),
      concentration: _concentration,
      productType: _productType,
      topNotes: _topNotes,
      heartNotes: _heartNotes,
      baseNotes: _baseNotes,
      accords: _accords,
      seasons: _seasons,
      dayScore: _dayScore,
      nightScore: _nightScore,
      longevity: _longevity,
      sillage: _sillage,
      fillLevel: _fillLevel,
      isWishlist: _isWishlist,
      inMonthlyTray: _isWishlist ? false : _inMonthlyTray,
      complimentsCount: widget.existingPerfume?.complimentsCount ?? 0,
      macerationStartDate: _isWishlist ? null : _macerationStartDate,
      price: parsedPrice,
      currency: _currency,
      bottleSizeMl: parsedSize,
      isArchived: widget.existingPerfume?.isArchived ?? false,
      archiveStatus: widget.existingPerfume?.archiveStatus ?? '',
      wouldRepurchase: widget.existingPerfume?.wouldRepurchase,
      categoryIds: _selectedCategoryIds,
      fragranticaUrl: _urlCtrl.text.trim(),
      imagePath: _imagePath,
      isFavorite: widget.existingPerfume?.isFavorite ?? false,
      notesMemo: _memoCtrl.text.trim(),
      isSample: false,
      createdAt: widget.existingPerfume?.createdAt ?? DateTime.now(),
    );

    if (_isEditing) {
      await state.updatePerfume(perfume);
    } else {
      await state.addPerfume(perfume);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? strings.editPerfume : strings.newPerfumeTitle),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton(
              onPressed: _savePerfume,
              child: Text(strings.save),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 72),
        children: [
          // Quick-Fill Fragrantica Catalog Search (for super fast real-time adding!)
          if (!_isEditing) ...[
            Card(
              color: theme.colorScheme.primary.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            state.useOfflineDatabase
                                ? strings.t(
                                    'Smart Search (23,800+ Offline DB & Fragrantica)',
                                    'بحث ذكي (+23,800 عطر أوفلاين + فراغرانتيكا)',
                                  )
                                : strings.t(
                                    'Import from Fragrantica or AI',
                                    'استيراد من فراغرانتيكا أو الذكاء الاصطناعي',
                                  ),
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _quickSearchCtrl,
                            onChanged: _onOfflineQueryChanged,
                            decoration: InputDecoration(
                              hintText: state.useOfflineDatabase
                                  ? strings.t(
                                      'Search 23,800+ perfumes offline...',
                                      'ابحثي في +23,800 عطر أوفلاين...',
                                    )
                                  : strings.t(
                                      'Type perfume name for Fragrantica / AI...',
                                      'اكتبي اسم العطر لبحث فراغرانتيكا أو AI...',
                                    ),
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _quickQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded, size: 18),
                                      onPressed: () {
                                        _quickSearchCtrl.clear();
                                        _onOfflineQueryChanged('');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _isAiLoading ? null : _runAiAutofill,
                          icon: _isAiLoading
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.auto_awesome_rounded, size: 16),
                          label: Text(
                            state.tavilyApiKey.isNotEmpty
                                ? strings.t('Web+AI', 'ويب+ذكاء')
                                : strings.t('AI', 'ذكاء'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Primary 100% accurate live importer for brand-new 2025/2026 releases!
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _isAiLoading ? null : _openFragranticaBrowser,
                        icon: const Icon(Icons.language_rounded, size: 18),
                        label: Text(
                          strings.t(
                            'Browse Fragrantica & Import (100% Accurate)',
                            'تصفّح فراغرانتيكا واستيراد مباشر (دقة 100%)',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAiLoading
                                ? null
                                : () => _runBottleScan(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined, size: 17),
                            label: Text(strings.t('Scan Bottle', 'تصوير الإزازة')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isAiLoading
                                ? null
                                : () => _runBottleScan(ImageSource.gallery),
                            icon: const Icon(Icons.image_search_outlined, size: 17),
                            label: Text(strings.t('Scan Photo', 'صورة من المعرض')),
                          ),
                        ),
                      ],
                    ),
                    if (_aiCandidates.isNotEmpty) ...[
                      const Divider(height: 20),
                      Text(
                        strings.t(
                          'Found ${_aiCandidates.length} matches — tap the one you own:',
                          'تم العثور على ${_aiCandidates.length} نتائج — اختاري العطر اللي عندك:',
                        ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ..._aiCandidates.map((match) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor:
                                  AppColors.accordColor(match.primaryAccord),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                            title: Text(
                              match.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${match.brand} • ${ScentTranslator.concentration(match.concentration, state.isArabic)} • ${ScentTranslator.accord(match.primaryAccord, state.isArabic)}',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _applyQuickFill(match),
                          )),
                    ],
                    if (state.useOfflineDatabase && _isSearchingOffline) ...[
                      const SizedBox(height: 10),
                      const LinearProgressIndicator(minHeight: 2),
                    ] else if (state.useOfflineDatabase && _offlineMatches.isNotEmpty) ...[
                      const Divider(height: 18),
                      Text(
                        strings.t(
                          '${_offlineMatches.length} offline suggestions (tap to fill):',
                          '${_offlineMatches.length} اقتراح من قاعدة البيانات (اضغطي للاختيار):',
                        ),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 280),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: _offlineMatches.length,
                          itemBuilder: (_, idx) {
                            final entry = _offlineMatches[idx];
                            return ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 14,
                                backgroundColor:
                                    AppColors.accordColor(entry.primaryAccord),
                                child: const Icon(
                                  Icons.spa_outlined,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                entry.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${entry.brand} • ${ScentTranslator.concentration(entry.inferredConcentration, state.isArabic)} • ${ScentTranslator.accord(entry.primaryAccord, state.isArabic)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.bolt_rounded, size: 18),
                              onTap: () => _applyQuickFill(entry.toPerfume()),
                            );
                          },
                        ),
                      ),
                    ] else if (state.useOfflineDatabase && _quickQuery.trim().length >= 2) ...[
                      const SizedBox(height: 8),
                      Text(
                        strings.t(
                          'No exact offline match — tap "Browse Fragrantica & Import" above!',
                          'مفيش تطابق أوفلاين — اضغطي "تصفّح فراغرانتيكا واستيراد مباشر" فوق!',
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // Basic Info
          Text(strings.basicInfo, style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(labelText: strings.perfumeName),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _brandCtrl,
            decoration: InputDecoration(labelText: strings.brandName),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: SeedData.concentrations.contains(_concentration)
                ? _concentration
                : 'EDP',
            decoration: InputDecoration(labelText: strings.concentration),
            items: SeedData.concentrations
                .map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(ScentTranslator.concentration(c, state.isArabic)),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _concentration = v);
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: SeedData.productTypes.contains(_productType)
                ? _productType
                : 'Perfume',
            decoration: InputDecoration(
              labelText: strings.t('Product Type (for 3-Step Layering)', 'نوع المنتج (للايرنج)'),
            ),
            items: SeedData.productTypes
                .map((t) => DropdownMenuItem(
                      value: t,
                      child: Text(ScentTranslator.productType(t, state.isArabic)),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _productType = v);
            },
          ),
          const SizedBox(height: 12),
          // Optional Size (ml) + Price + Currency
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _sizeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: strings.t('Size (ml)', 'الحجم (مل)'),
                    hintText: '100',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: strings.t('Price (optional)', 'السعر (اختياري)'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _currency,
                  decoration: InputDecoration(
                    labelText: strings.t('Currency', 'العملة'),
                  ),
                  items: const ['EGP', 'SAR', 'AED', 'USD', 'EUR']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _currency = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(strings.t('Add to Wishlist (Not bought yet)', 'إضافة لقائمة الأمنيات (Wishlist)')),
            subtitle: Text(
              strings.t(
                'Check similarity & layering matches with your wardrobe before buying',
                'هيفحصلك هل هو مكرر شبه حاجة عندك ولا هيليق لايرنج مع عطورك',
              ),
              style: theme.textTheme.bodySmall,
            ),
            value: _isWishlist,
            onChanged: (v) => setState(() => _isWishlist = v),
          ),
          if (!_isWishlist) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.t('Pin to Monthly Tray ✨', 'تثبيت في صينية الشهر ✨')),
              value: _inMonthlyTray,
              onChanged: (v) => setState(() => _inMonthlyTray = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(strings.t('Track Maceration Timer ⏳', 'تفعيل عدّاد التعتيق ⏳')),
              subtitle: Text(
                _macerationStartDate != null
                    ? strings.t(
                        'Started ${_macerationStartDate!.year}-${_macerationStartDate!.month}-${_macerationStartDate!.day}',
                        'بدأ في ${_macerationStartDate!.year}-${_macerationStartDate!.month}-${_macerationStartDate!.day}',
                      )
                    : strings.t(
                        'Great for new Middle Eastern / Arabic bottles',
                        'ممتاز للعطور الجديدة والعربية لمتابعة استقرار الثبات',
                      ),
                style: theme.textTheme.bodySmall,
              ),
              value: _macerationStartDate != null,
              onChanged: (v) => setState(() {
                _macerationStartDate = v ? DateTime.now() : null;
              }),
            ),
            _LabeledSlider(
              label: strings.t('Bottle Fill', 'كمية الإزازة'),
              value: _fillLevel,
              onChanged: (v) => setState(() => _fillLevel = v),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _urlCtrl,
            decoration: InputDecoration(
              labelText: strings.fragranticaUrl,
              prefixIcon: const Icon(Icons.link_rounded),
            ),
          ),

          const SizedBox(height: 20),

          // Bottle Photo Picker
          Text(strings.bottlePhoto, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              if (_imagePath != null && _imagePath!.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: (kIsWeb ||
                          _imagePath!.startsWith('http') ||
                          _imagePath!.startsWith('blob:'))
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _imagePath!,
                            width: 60,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        )
                      : (platform_img.buildLocalFileImage(
                            _imagePath!,
                            width: 60,
                            height: 76,
                            borderRadius: 12,
                          ) ??
                          const SizedBox.shrink()),
                ),
              OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(strings.fromGallery),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined, size: 18),
                label: Text(strings.fromCamera),
              ),
              if (_imagePath != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: strings.removePhoto,
                  onPressed: () => setState(() => _imagePath = null),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ],
          ),

          const SizedBox(height: 22),

          // Occasion Categories
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(strings.occasionsCategories, style: theme.textTheme.titleLarge),
              TextButton(
                onPressed: () => _showInlineNewCategoryDialog(state),
                child: Text(strings.addCustomCategory),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: state.categories.map((cat) {
              final selected = _selectedCategoryIds.contains(cat.id);
              return FilterChip(
                label: Text(cat.label(state.isArabic)),
                selected: selected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedCategoryIds.add(cat.id);
                    } else {
                      _selectedCategoryIds.remove(cat.id);
                    }
                  });
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 22),

          // Fragrance Pyramid Notes Editor
          Text(strings.fragrancePyramid, style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          _NoteEditorSection(
            label: strings.topNotes,
            controller: _topNoteCtrl,
            notes: _topNotes,
            hint: strings.addNoteHint,
            onAdd: () => _addNote(_topNotes, _topNoteCtrl),
            onRemove: (n) => setState(() => _topNotes.remove(n)),
          ),
          const SizedBox(height: 12),
          _NoteEditorSection(
            label: strings.heartNotes,
            controller: _heartNoteCtrl,
            notes: _heartNotes,
            hint: strings.addNoteHint,
            onAdd: () => _addNote(_heartNotes, _heartNoteCtrl),
            onRemove: (n) => setState(() => _heartNotes.remove(n)),
          ),
          const SizedBox(height: 12),
          _NoteEditorSection(
            label: strings.baseNotes,
            controller: _baseNoteCtrl,
            notes: _baseNotes,
            hint: strings.addNoteHint,
            onAdd: () => _addNote(_baseNotes, _baseNoteCtrl),
            onRemove: (n) => setState(() => _baseNotes.remove(n)),
          ),

          const SizedBox(height: 22),

          // Main Accords Editor
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(strings.mainAccords, style: theme.textTheme.titleLarge),
              TextButton.icon(
                onPressed: _showAddAccordDialog,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(strings.addAccord),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _accords.map((accord) {
              final color = AppColors.accordColor(accord.name);
              return InputChip(
                backgroundColor: color.withValues(alpha: 0.22),
                label: Text(
                  ScentTranslator.accord(accord.name, state.isArabic),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                onDeleted: () => setState(() => _accords.remove(accord)),
              );
            }).toList(),
          ),

          const SizedBox(height: 22),

          // Season & Performance Sliders
          Text(strings.seasonAndTime, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  _LabeledSlider(
                    label: strings.spring,
                    value: _seasons.spring,
                    onChanged: (v) =>
                        setState(() => _seasons = _seasons.copyWith(spring: v)),
                  ),
                  _LabeledSlider(
                    label: strings.summer,
                    value: _seasons.summer,
                    onChanged: (v) =>
                        setState(() => _seasons = _seasons.copyWith(summer: v)),
                  ),
                  _LabeledSlider(
                    label: strings.fall,
                    value: _seasons.fall,
                    onChanged: (v) =>
                        setState(() => _seasons = _seasons.copyWith(fall: v)),
                  ),
                  _LabeledSlider(
                    label: strings.winter,
                    value: _seasons.winter,
                    onChanged: (v) =>
                        setState(() => _seasons = _seasons.copyWith(winter: v)),
                  ),
                  const Divider(),
                  _LabeledSlider(
                    label: strings.day,
                    value: _dayScore,
                    onChanged: (v) => setState(() => _dayScore = v),
                  ),
                  _LabeledSlider(
                    label: strings.night,
                    value: _nightScore,
                    onChanged: (v) => setState(() => _nightScore = v),
                  ),
                  const Divider(),
                  _LabeledSlider(
                    label: strings.longevity,
                    value: _longevity,
                    min: 1.0,
                    max: 5.0,
                    displayValue: '${_longevity.toStringAsFixed(1)} / 5',
                    onChanged: (v) => setState(() => _longevity = v),
                  ),
                  _LabeledSlider(
                    label: strings.sillage,
                    value: _sillage,
                    min: 1.0,
                    max: 5.0,
                    displayValue: '${_sillage.toStringAsFixed(1)} / 5',
                    onChanged: (v) => setState(() => _sillage = v),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),
          TextField(
            controller: _memoCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: strings.personalNotes,
            ),
          ),

          // #5 Live Anti-Redundancy Alert while adding a new perfume!
          if (widget.existingPerfume == null &&
              state.ownedPerfumes.isNotEmpty &&
              (_topNotes.isNotEmpty ||
                  _heartNotes.isNotEmpty ||
                  _baseNotes.isNotEmpty ||
                  _accords.isNotEmpty))
            Builder(builder: (ctx) {
              final draft = Perfume(
                id: '__draft__',
                name: _nameCtrl.text.trim(),
                brand: _brandCtrl.text.trim(),
                topNotes: _topNotes,
                heartNotes: _heartNotes,
                baseNotes: _baseNotes,
                accords: _accords,
                price: double.tryParse(_priceCtrl.text.trim()),
                currency: _currency,
                createdAt: DateTime.now(),
              );
              final rep = state.analyzeRedundancy(draft);
              if (rep.maxOverlapPercent < 60 || rep.matches.isEmpty) {
                return const SizedBox.shrink();
              }
              final top = rep.matches.first;
              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        color: Colors.orange,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          strings.t(
                            '🛡️ Overlap Guard: ${rep.maxOverlapPercent}% similar to "${top.perfume.name}" already in your wardrobe!',
                            '🛡️ تنبيه تكرار: شبه "${top.perfume.name}" اللي عندك بالفعل بنسبة ${rep.maxOverlapPercent}%!',
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: _savePerfume,
              icon: const Icon(Icons.check_rounded),
              label: Text(strings.save),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _NoteEditorSection extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final List<String> notes;
  final String hint;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  const _NoteEditorSection({
    required this.label,
    required this.controller,
    required this.notes,
    required this.hint,
    required this.onAdd,
    required this.onRemove,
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
            Text(
              label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    onSubmitted: (_) => onAdd(),
                    decoration: InputDecoration(
                      hintText: hint,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: notes
                    .map((n) => InputChip(
                          label: Text(
                            ScentTranslator.note(
                              n,
                              AppStateScope.of(context).isArabic,
                            ),
                          ),
                          onDeleted: () => onRemove(n),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String? displayValue;
  final ValueChanged<double> onChanged;

  const _LabeledSlider({
    required this.label,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    this.displayValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: 48,
          child: Text(
            displayValue ?? '${(value * 100).round()}%',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ],
    );
  }
}
