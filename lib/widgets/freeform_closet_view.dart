import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/closet_shelf.dart';
import '../models/perfume.dart';
import '../screens/closet_map_screen.dart';
import '../screens/perfume_detail_screen.dart';
import '../screens/seasonal_swap_screen.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'platform_image_stub.dart'
    if (dart.library.io) 'platform_image_io.dart' as platform_img;

/// Interactive Freeform 2D Closet Map where users drag & drop bottles freely
/// anywhere on each shelf (supports 40+ bottles per shelf, optional real shelf
/// photo background, pinch/slider zoom, live 2D Neighbor GPS, and Layering
/// dual-spotlight).
class FreeformClosetView extends StatefulWidget {
  final List<String> initialHighlightIds;
  final List<String> initialHighlightRoles;
  final String externalSearchQuery;
  final Set<String>? activeFilterIds;
  final ValueChanged<bool>? onDragActiveChanged;
  final bool isFullScreen;

  const FreeformClosetView({
    super.key,
    this.initialHighlightIds = const [],
    this.initialHighlightRoles = const [],
    this.externalSearchQuery = '',
    this.activeFilterIds,
    this.onDragActiveChanged,
    this.isFullScreen = false,
  });

  @override
  State<FreeformClosetView> createState() => _FreeformClosetViewState();
}

class _FreeformClosetViewState extends State<FreeformClosetView>
    with SingleTickerProviderStateMixin {
  String? _activeShelfId;
  List<String> _selectedIds = [];
  List<String> _selectedRoles = [];
  double _zoom = 1.0;
  double? _liveIconScale;
  String? _liveIconScaleShelfId;
  bool _showLabels = true;

  // Live 60fps drag tracking
  String? _draggingId;
  double _dragX = 0.5;
  double _dragY = 0.5;
  double _canvasWidth = 360;
  double _canvasHeight = 360;

  late final AnimationController _pulseCtrl;
  bool _didInitSelection = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _selectedIds = [...widget.initialHighlightIds];
    _selectedRoles = [...widget.initialHighlightRoles];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitSelection) {
      _didInitSelection = true;
      final state = AppStateScope.of(context);
      if (_selectedIds.isNotEmpty) {
        final loc = state.locatePerfumeInCloset(_selectedIds.first);
        if (loc != null) _activeShelfId = loc.shelf.id;
      }
      if (_activeShelfId == null && state.closetShelves.isNotEmpty) {
        _activeShelfId = state.closetShelves.first.id;
      }
    }
  }

  @override
  void didUpdateWidget(covariant FreeformClosetView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.externalSearchQuery != oldWidget.externalSearchQuery) {
      _syncExternalSearch();
    }
  }

  void _syncExternalSearch() {
    final q = widget.externalSearchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      if (_selectedRoles.isNotEmpty && _selectedRoles.first == 'search') {
        setState(() {
          _selectedIds = [];
          _selectedRoles = [];
        });
      }
      return;
    }
    final state = AppStateScope.of(context);
    final matches = state.ownedPerfumes.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q);
    }).toList();
    if (matches.isEmpty) return;

    final matchedIds = matches.map((p) => p.id).take(6).toList();
    String? switchShelf;
    for (final id in matchedIds) {
      final loc = state.locatePerfumeInCloset(id);
      if (loc != null) {
        switchShelf = loc.shelf.id;
        break;
      }
    }
    setState(() {
      _selectedIds = matchedIds;
      _selectedRoles = List.filled(matchedIds.length, 'search');
      if (switchShelf != null) _activeShelfId = switchShelf;
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _showAddOrRenameShelfDialog(
    BuildContext context,
    AppState state, {
    ClosetShelf? existing,
  }) async {
    final s = state.strings;
    final ctrl = TextEditingController(text: existing?.name ?? '');
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null
              ? s.t('Add Closet Shelf', 'إضافة رف جديد في الدولاب')
              : s.t('Rename Shelf', 'تعديل اسم الرف'),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: s.t(
              'e.g. Top Shelf — Winter, Vanity Tray...',
              'مثلاً: الرف العلوي — الشتاء، التسريحة...',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: Text(s.save),
          ),
        ],
      ),
    );
    if (result == null || result.isEmpty) return;
    if (existing == null) {
      final created = await state.addClosetShelf(result);
      if (mounted) setState(() => _activeShelfId = created.id);
    } else {
      await state.renameClosetShelf(existing.id, result);
    }
  }

  Future<void> _pickShelfPhoto(
    BuildContext context,
    AppState state,
    ClosetShelf shelf,
  ) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 78,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    String? storedPath;
    if (kIsWeb) {
      storedPath = 'data:image/jpeg;base64,${base64Encode(bytes)}';
    } else {
      storedPath = await platform_img.saveBytesToLocalFile(
        bytes,
        'shelf_${shelf.id}_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      storedPath ??= picked.path;
    }
    await state.setClosetShelfPhoto(shelf.id, storedPath);
  }

  Future<void> _showMoveToShelfDialog(
    BuildContext context,
    AppState state,
    Perfume perfume,
    String currentShelfId,
  ) async {
    final s = state.strings;
    final others =
        state.closetShelves.where((sh) => sh.id != currentShelfId).toList();
    if (others.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.t(
            'Add another shelf first (+ New Shelf).',
            'ضيفي رف تاني الأول من زرار (+ رف جديد).',
          )),
        ),
      );
      return;
    }
    final chosen = await showModalBottomSheet<ClosetShelf>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  s.t(
                    'Move "${perfume.name}" to Shelf',
                    'نقل "${perfume.name}" لرف تاني',
                  ),
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
            ...others.map((sh) => ListTile(
                  leading: const Icon(Icons.shelves),
                  title: Text(sh.name),
                  subtitle: Text('${sh.placements.length}'),
                  onTap: () => Navigator.pop(ctx, sh),
                )),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
    if (chosen == null) return;
    await state.placeOrMovePerfumeOnShelf(
      shelfId: chosen.id,
      perfumeId: perfume.id,
      x: 0.5,
      y: 0.55,
    );
    if (mounted) {
      setState(() {
        _activeShelfId = chosen.id;
        _selectedIds = [perfume.id];
        _selectedRoles = [];
      });
    }
  }

  Widget _buildShelfBackground(ClosetShelf shelf, bool isDark) {
    final photo = shelf.photoPath;
    if (photo != null && photo.isNotEmpty) {
      Widget? img;
      if (kIsWeb || photo.startsWith('data:') || photo.startsWith('http')) {
        img = Image.network(
          photo,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        );
      } else {
        img = platform_img.buildLocalFileImage(
          photo,
          width: double.infinity,
          height: double.infinity,
          borderRadius: 0,
        );
      }
      if (img != null) {
        return Stack(
          fit: StackFit.expand,
          children: [
            img,
            Container(
              color: Colors.black.withValues(alpha: 0.28),
            ),
          ],
        );
      }
    }

    // Warm Luxury Wooden Closet Canvas
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [
                  Color(0xFF231D18),
                  Color(0xFF2E251D),
                  Color(0xFF3A2D22),
                ]
              : const [
                  Color(0xFFF3ECE0),
                  Color(0xFFFAF5EC),
                  Color(0xFFEAD9BF),
                ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.strings;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final shelves = state.closetShelves;

    if (shelves.isEmpty) {
      return const SizedBox.shrink();
    }

    final activeShelf = shelves.firstWhere(
      (sh) => sh.id == _activeShelfId,
      orElse: () => shelves.first,
    );

    // Filter out any deleted/missing placements safely
    final placedEntries = <(ClosetPlacement, Perfume)>[];
    for (final pl in activeShelf.placements) {
      final p = state.getPerfumeById(pl.perfumeId);
      if (p != null && !p.isArchived) {
        placedEntries.add((pl, p));
      }
    }
    // Sort by depth (y ascending) so front bottles naturally sit visually in front of back bottles!
    placedEntries.sort((a, b) => a.$1.y.compareTo(b.$1.y));

    // Compute live locations & neighbor set for currently highlighted bottles
    final selectedSet = _selectedIds.toSet();
    final neighborSet = <String>{};
    final locations = <(String, String?, ClosetLocationInfo?)>[];
    for (int i = 0; i < _selectedIds.length; i++) {
      final id = _selectedIds[i];
      final role = i < _selectedRoles.length ? _selectedRoles[i] : null;
      final loc = state.locatePerfumeInCloset(id);
      locations.add((id, role, loc));
      if (loc != null) {
        if (loc.frontNeighbor != null) neighborSet.add(loc.frontNeighbor!.id);
        if (loc.leftNeighbor != null) neighborSet.add(loc.leftNeighbor!.id);
        if (loc.rightNeighbor != null) neighborSet.add(loc.rightNeighbor!.id);
      }
    }

    final unplaced = state.unplacedOwnedPerfumes;
    final hasTargets = selectedSet.isNotEmpty;
    final filterSet = widget.activeFilterIds;
    final iconScale = (_liveIconScale != null &&
            _liveIconScaleShelfId == activeShelf.id)
        ? _liveIconScale!
        : activeShelf.iconScale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. SHELF TABS + ADD NEW SHELF
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(
            children: [
              ...shelves.map((sh) {
                final isSelected = sh.id == activeShelf.id;
                final hasHit = _selectedIds.any(
                  (id) => state.locatePerfumeInCloset(id)?.shelf.id == sh.id,
                );
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: InkWell(
                    onTap: () => setState(() => _activeShelfId = sh.id),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          width: hasHit && !isSelected ? 1.8 : 1.0,
                          color: isSelected || hasHit
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            hasHit ? '🔦' : (sh.photoPath != null ? '📸' : '🗄️'),
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            sh.name,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? theme.colorScheme.onPrimary
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.black.withValues(alpha: 0.2)
                                  : theme.colorScheme.primary
                                      .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              '${sh.placements.length}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isSelected
                                    ? theme.colorScheme.onPrimary
                                    : theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: const Size(0, 36),
                ),
                onPressed: () => _showAddOrRenameShelfDialog(context, state),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: Text(s.t('New Shelf', 'رف جديد')),
              ),
            ],
          ),
        ),

        const SizedBox(height: 10),

        // 2. LIVE 2D SPATIAL GPS & NEIGHBOR LANDMARKS CARD
        if (locations.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.55),
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...locations.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final (pid, role, loc) = entry.value;
                    final perfume = state.getPerfumeById(pid);
                    if (perfume == null) return const SizedBox.shrink();

                    final badgeText = role == null || role == 'search'
                        ? s.t('📍 Location', '📍 المكان')
                        : role;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (idx > 0)
                          Divider(
                            height: 16,
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.25),
                          ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                badgeText,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                perfume.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (idx == 0)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.t('Clear Spotlight', 'إظهار الكل'),
                                onPressed: () => setState(() {
                                  _selectedIds = [];
                                  _selectedRoles = [];
                                }),
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (loc == null)
                          Text(
                            s.t(
                              '📦 Not placed on a shelf yet — tap it in the tray below to drop it here!',
                              '📦 لسه متحددش مكانه على رف — اضغط عليه من سلة "لسه مترتبتش" تحت عشان ينزل على الرف!',
                            ),
                            style: theme.textTheme.bodySmall,
                          )
                        else ...[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _GpsChip(
                                label:
                                    '🗄️ ${loc.shelf.name}',
                                isAccent: false,
                              ),
                              _GpsChip(
                                label: loc.depthZone(state.isArabic),
                                isAccent: false,
                              ),
                              _GpsChip(
                                label: loc.horizZone(state.isArabic),
                                isAccent: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (loc.frontNeighbor != null)
                                _NeighborPill(
                                  icon: '⬇️',
                                  label: s.t(
                                    'In front: ${loc.frontNeighbor!.name}',
                                    'قدامها: ${loc.frontNeighbor!.name}',
                                  ),
                                )
                              else
                                _NeighborPill(
                                  icon: '✋',
                                  label: s.t(
                                    'Clear in front (easy reach)',
                                    'مفتوحة قدام إيدك مباشرة',
                                  ),
                                ),
                              if (loc.leftNeighbor != null)
                                _NeighborPill(
                                  icon: '⬅️',
                                  label: s.t(
                                    'Left: ${loc.leftNeighbor!.name}',
                                    'شمالها: ${loc.leftNeighbor!.name}',
                                  ),
                                ),
                              if (loc.rightNeighbor != null)
                                _NeighborPill(
                                  icon: '➡️',
                                  label: s.t(
                                    'Right: ${loc.rightNeighbor!.name}',
                                    'يمينها: ${loc.rightNeighbor!.name}',
                                  ),
                                ),
                            ],
                          ),
                          if (locations.length == 1) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(Icons.open_in_new_rounded,
                                      size: 15),
                                  label: Text(s.t('Open Details', 'التفاصيل')),
                                  onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PerfumeDetailScreen(
                                        perfumeId: perfume.id,
                                      ),
                                    ),
                                  ),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                      Icons.drive_file_move_outlined,
                                      size: 15),
                                  label: Text(s.t('Move Shelf', 'نقل لرف')),
                                  onPressed: () => _showMoveToShelfDialog(
                                    context,
                                    state,
                                    perfume,
                                    loc.shelf.id,
                                  ),
                                ),
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: const Icon(
                                      Icons.remove_circle_outline,
                                      size: 15),
                                  label: Text(s.t('Unplace', 'شيل من الرف')),
                                  onPressed: () async {
                                    await state
                                        .removePerfumeFromCloset(perfume.id);
                                    if (mounted) {
                                      setState(() {
                                        _selectedIds = [];
                                        _selectedRoles = [];
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ],
                    );
                  }),
                ],
              ),
            ),
          ),

        // 3. CANVAS TOOLBAR (Zoom Slider + Icon Size Slider + Labels + Photo + Tidy + Expand)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Row(
                children: [
                  Tooltip(
                    message: s.t('Shelf Zoom', 'تقريب الرف'),
                    child: const Icon(Icons.zoom_in_rounded, size: 17),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7),
                        overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 14),
                      ),
                      child: Slider(
                        value: _zoom,
                        min: 1.0,
                        max: 2.2,
                        onChanged: (v) => setState(() => _zoom = v),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${(_zoom * 100).round()}%',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: _showLabels
                        ? s.t('Hide Names', 'إخفاء الأسامي')
                        : s.t('Show Names', 'إظهار الأسامي'),
                    onPressed: () =>
                        setState(() => _showLabels = !_showLabels),
                    icon: Icon(
                      _showLabels
                          ? Icons.label_rounded
                          : Icons.label_off_outlined,
                      size: 19,
                      color: _showLabels ? theme.colorScheme.primary : null,
                    ),
                  ),
                  if (!widget.isFullScreen)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: s.t('Full Screen Map', 'تكبير الخريطة'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ClosetMapScreen(
                            initialHighlightIds: _selectedIds,
                            initialHighlightRoles: _selectedRoles,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.open_in_full_rounded, size: 18),
                    ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    onSelected: (action) async {
                      if (action == 'swap') {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const SeasonalSwapScreen(),
                          ),
                        );
                      } else if (action == 'rename') {
                        await _showAddOrRenameShelfDialog(
                          context,
                          state,
                          existing: activeShelf,
                        );
                      } else if (action == 'photo') {
                        await _pickShelfPhoto(context, state, activeShelf);
                      } else if (action == 'clear_photo') {
                        await state.setClosetShelfPhoto(activeShelf.id, null);
                      } else if (action == 'tidy') {
                        await state.autoTidyClosetShelf(activeShelf.id);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(s.t(
                                '✨ Shelf neatly aligned — drag any bottle freely anytime!',
                                '✨ تم تنسيق الرف — وتقدر تسحب أي إزازة بحرية في أي وقت!',
                              )),
                            ),
                          );
                        }
                      } else if (action == 'delete') {
                        await state.deleteClosetShelf(activeShelf.id);
                        if (mounted && state.closetShelves.isNotEmpty) {
                          setState(() =>
                              _activeShelfId = state.closetShelves.first.id);
                        }
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'swap',
                        child: Text(s.t(
                          '🔄 Seasonal Closet Swap',
                          '🔄 مساعد التبديل الموسمي',
                        )),
                      ),
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(
                            s.t('✏️ Rename Shelf', '✏️ تعديل اسم الرف')),
                      ),
                      PopupMenuItem(
                        value: 'photo',
                        child: Text(s.t(
                          '📸 Set Real Shelf Photo',
                          '📸 وضع صورة الرف الحقيقية كخلفية',
                        )),
                      ),
                      if (activeShelf.photoPath != null)
                        PopupMenuItem(
                          value: 'clear_photo',
                          child: Text(s.t(
                            '🪵 Reset to Wood Shelf',
                            '🪵 رجوع لخلفية الخشب',
                          )),
                        ),
                      PopupMenuItem(
                        value: 'tidy',
                        child: Text(
                            s.t('✨ Auto-Tidy Layout', '✨ ترتيب سريع')),
                      ),
                      if (shelves.length > 1)
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            s.t('🗑️ Delete Shelf', '🗑️ حذف الرف'),
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                    ],
                  ),
                ],
              ),

              // Bottle Icon Size Slider (per-shelf, persisted!)
              Row(
                children: [
                  Tooltip(
                    message: s.t('Bottle Icon Size', 'حجم أيقونات العطور'),
                    child: Icon(
                      Icons.photo_size_select_large_rounded,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.t('Icons', 'حجم العطور'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 7),
                        overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 14),
                      ),
                      child: Slider(
                        value: iconScale,
                        min: 0.55,
                        max: 1.45,
                        divisions: 18,
                        onChanged: (v) => setState(() {
                          _liveIconScaleShelfId = activeShelf.id;
                          _liveIconScale = v;
                        }),
                        onChangeEnd: (v) async {
                          await state.setClosetShelfIconScale(
                              activeShelf.id, v);
                          if (mounted) {
                            setState(() {
                              _liveIconScale = null;
                              _liveIconScaleShelfId = null;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${(iconScale * 100).round()}%',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  if ((iconScale - 1.0).abs() > 0.03)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: s.t('Reset Size', 'الحجم الافتراضي'),
                      onPressed: () async {
                        setState(() {
                          _liveIconScale = null;
                          _liveIconScaleShelfId = null;
                        });
                        await state.setClosetShelfIconScale(
                            activeShelf.id, 1.0);
                      },
                      icon: const Icon(Icons.restart_alt_rounded, size: 17),
                    ),
                ],
              ),
            ],
          ),
        ),

        // Hint line
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Text(
            s.t(
              '✋ Drag any bottle freely anywhere on the shelf • Tap once for Neighbor GPS',
              '✋ اسحب أي إزازة بحرية لأي مكان على الرف • اضغط عليها لعرض مكانها وجيرانها',
            ),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
        ),

        // 4. FREEFORM 2D DRAG & DROP CANVAS (Physical Left -> Right always LTR!)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final baseW = constraints.maxWidth;
              final baseH = widget.isFullScreen ? 420.0 : 340.0;
              final canvasW = math.max(baseW, baseW * _zoom);
              final canvasH = baseH * math.max(1.0, (_zoom + 1.0) / 2.0);
              _canvasWidth = canvasW;
              _canvasHeight = canvasH;

              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.35),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: _draggingId != null
                      ? const NeverScrollableScrollPhysics()
                      : const ClampingScrollPhysics(),
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: SizedBox(
                      width: canvasW,
                      height: canvasH,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Background (Real Photo OR Luxury Wood Shelf)
                          Positioned.fill(
                            child: _buildShelfBackground(activeShelf, isDark),
                          ),

                          // Soft non-forcing spatial zone guides (Left | Center | Right, Back / Front)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: _ClosetGuidesPainter(
                                  lineColor: (activeShelf.photoPath != null
                                          ? Colors.white
                                          : theme.colorScheme.onSurface)
                                      .withValues(alpha: 0.14),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 10,
                            right: 10,
                            child: IgnorePointer(
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _GuideLabel(
                                    text: s.t('↖ Back Left', '↖ شمال • ورا'),
                                    onPhoto: activeShelf.photoPath != null,
                                  ),
                                  _GuideLabel(
                                    text: s.t('⬆ Back Wall', '⬆ عمق الرف'),
                                    onPhoto: activeShelf.photoPath != null,
                                  ),
                                  _GuideLabel(
                                    text: s.t('Back Right ↗', 'يمين • ورا ↗'),
                                    onPhoto: activeShelf.photoPath != null,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 18,
                            left: 10,
                            right: 10,
                            child: IgnorePointer(
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _GuideLabel(
                                    text: s.t('↙ Front Left', '↙ شمال • قدام'),
                                    onPhoto: activeShelf.photoPath != null,
                                  ),
                                  _GuideLabel(
                                    text: s.t(
                                        '⬇ Front Edge (Hand)', '⬇ قدام إيدك'),
                                    onPhoto: activeShelf.photoPath != null,
                                    accent: true,
                                  ),
                                  _GuideLabel(
                                    text: s.t('Front Right ↘', 'يمين • قدام ↘'),
                                    onPhoto: activeShelf.photoPath != null,
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Empty Shelf Callout
                          if (placedEntries.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surface
                                        .withValues(alpha: 0.88),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    s.t(
                                      'Tap any perfume from the tray below to drop it onto this shelf, then drag it anywhere!',
                                      'اضغط على أي عطر من السلة تحت عشان ينزل على الرف ده، واسحبه لمكانه الحقيقي!',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                          // Front Wooden Shelf Plank Ledge
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 13,
                            child: IgnorePointer(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: isDark
                                        ? const [
                                            Color(0xFF564334),
                                            Color(0xFF2D221A),
                                          ]
                                        : const [
                                            Color(0xFFDAB98A),
                                            Color(0xFF9D7442),
                                          ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // DRAGGABLE FREEFORM BOTTLE NODES!
                          ...placedEntries.map((entry) {
                            final (pl, perfume) = entry;
                            final isDragging = _draggingId == perfume.id;
                            final x = isDragging ? _dragX : pl.x;
                            final y = isDragging ? _dragY : pl.y;
                            final isLit = selectedSet.contains(perfume.id);
                            final isNeighbor =
                                !isLit && neighborSet.contains(perfume.id);
                            final matchesWardrobeFilter = filterSet == null ||
                                filterSet.contains(perfume.id);

                            final dimmed = (!isDragging &&
                                    hasTargets &&
                                    !isLit &&
                                    !isNeighbor) ||
                                (!hasTargets && !matchesWardrobeFilter);

                            String? badge;
                            if (isLit) {
                              final sIdx = _selectedIds.indexOf(perfume.id);
                              if (sIdx >= 0 &&
                                  sIdx < _selectedRoles.length &&
                                  _selectedRoles[sIdx] != 'search') {
                                badge = _selectedRoles[sIdx].split(' ').first;
                              } else {
                                badge = '📍';
                              }
                            }

                            final tokenWidth = ((_showLabels ? 62.0 : 40.0) * iconScale)
                                .clamp(24.0, 96.0);
                            final tokenHeight = ((_showLabels ? 64.0 : 44.0) * iconScale)
                                .clamp(26.0, 98.0);
                            final tokenPad = (4.0 * iconScale).clamp(2.0, 7.0);
                            final tokenRadius = (12.0 * iconScale).clamp(7.0, 16.0);
                            final labelFontSize = (9.5 * iconScale).clamp(7.5, 13.0);
                            final leftPx = (x * canvasW - tokenWidth / 2)
                                .clamp(4.0, canvasW - tokenWidth - 4.0);
                            final topPx = (y * canvasH - tokenHeight / 2)
                                .clamp(18.0, canvasH - tokenHeight - 16.0);

                            return Positioned(
                              key: ValueKey('node_${perfume.id}'),
                              left: leftPx,
                              top: topPx,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  setState(() {
                                    _selectedIds = [perfume.id];
                                    _selectedRoles = [];
                                  });
                                },
                                onPanDown: (_) {
                                  widget.onDragActiveChanged?.call(true);
                                },
                                onPanStart: (_) {
                                  widget.onDragActiveChanged?.call(true);
                                  setState(() {
                                    _draggingId = perfume.id;
                                    _dragX = pl.x;
                                    _dragY = pl.y;
                                  });
                                },
                                onPanUpdate: (details) {
                                  if (_draggingId != perfume.id) return;
                                  setState(() {
                                    _dragX = (_dragX +
                                            details.delta.dx / _canvasWidth)
                                        .clamp(0.04, 0.96);
                                    _dragY = (_dragY +
                                            details.delta.dy / _canvasHeight)
                                        .clamp(0.08, 0.89);
                                  });
                                },
                                onPanEnd: (_) async {
                                  final finalX = _dragX;
                                  final finalY = _dragY;
                                  widget.onDragActiveChanged?.call(false);
                                  setState(() {
                                    _draggingId = null;
                                    _selectedIds = [perfume.id];
                                    _selectedRoles = [];
                                  });
                                  await state.placeOrMovePerfumeOnShelf(
                                    shelfId: activeShelf.id,
                                    perfumeId: perfume.id,
                                    x: finalX,
                                    y: finalY,
                                  );
                                },
                                onPanCancel: () {
                                  widget.onDragActiveChanged?.call(false);
                                  if (_draggingId != null) {
                                    setState(() => _draggingId = null);
                                  }
                                },
                                child: AnimatedBuilder(
                                  animation: _pulseCtrl,
                                  builder: (_, child) {
                                    final pulse = isLit ? _pulseCtrl.value : 0.0;
                                    final scale = isDragging
                                        ? 1.18
                                        : isLit
                                            ? (1.06 + pulse * 0.08)
                                            : 1.0;
                                    return Transform.scale(
                                      scale: scale,
                                      child: Opacity(
                                        opacity: dimmed ? 0.27 : 1.0,
                                        child: Container(
                                          width: tokenWidth,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: tokenPad,
                                            vertical: tokenPad,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.surface
                                                .withValues(alpha: 0.94),
                                            borderRadius:
                                                BorderRadius.circular(tokenRadius),
                                            border: Border.all(
                                              width: isLit || isDragging
                                                  ? 2.2
                                                  : isNeighbor
                                                      ? 1.6
                                                      : 1.0,
                                              color: isLit || isDragging
                                                  ? const Color(0xFFD4A044)
                                                  : isNeighbor
                                                      ? theme
                                                          .colorScheme.primary
                                                      : theme
                                                          .colorScheme.outline
                                                          .withValues(
                                                              alpha: 0.7),
                                            ),
                                            boxShadow: [
                                              if (isLit)
                                                BoxShadow(
                                                  color: const Color(0xFFD4A044)
                                                      .withValues(
                                                    alpha: 0.35 + pulse * 0.38,
                                                  ),
                                                  blurRadius:
                                                      10 + pulse * 10,
                                                  spreadRadius:
                                                      1 + pulse * 3,
                                                )
                                              else
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(
                                                    alpha: isDragging
                                                        ? 0.28
                                                        : 0.12,
                                                  ),
                                                  blurRadius:
                                                      isDragging ? 14 : 6,
                                                  offset: const Offset(0, 3),
                                                ),
                                            ],
                                          ),
                                          child: child,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Stack(
                                        clipBehavior: Clip.none,
                                        alignment: Alignment.topCenter,
                                        children: [
                                          _MiniBottleToken(
                                            perfume: perfume,
                                            scale: iconScale,
                                          ),
                                          if (badge != null)
                                            Positioned(
                                              top: -8,
                                              right: -8,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 4,
                                                  vertical: 1,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xFFD4A044),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  badge,
                                                  style: const TextStyle(
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      if (_showLabels) ...[
                                        SizedBox(
                                            height: (3.0 * iconScale)
                                                .clamp(1.5, 5.0)),
                                        Text(
                                          perfume.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: labelFontSize,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        // 5. UNPLACED BOTTLES TRAY
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.7),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.t(
                          '📦 Unplaced Perfumes (${unplaced.length})',
                          '📦 عطور لسه متوزعتش على الأرفف (${unplaced.length})',
                        ),
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (unplaced.length >= 2)
                      TextButton(
                        onPressed: () =>
                            state.placeAllUnplacedOnShelf(activeShelf.id),
                        child: Text(
                          s.t('Place All Here', 'نزّل الكل هنا'),
                        ),
                      ),
                  ],
                ),
                if (unplaced.isEmpty)
                  Text(
                    s.t(
                      '✅ Every perfume in your wardrobe has a spot on your shelves!',
                      '✅ كل عطورك متوزعة على أرفف دولابك!',
                    ),
                    style: theme.textTheme.bodySmall,
                  )
                else ...[
                  Text(
                    s.t(
                      'Tap any bottle to drop it onto "${activeShelf.name}", then drag it anywhere.',
                      'اضغط على أي عطر عشان ينزل على "${activeShelf.name}" وبعدين اسحبه لمكانه الحقيقي.',
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: unplaced.map((p) {
                      final color = AppColors.accordColor(p.primaryAccord);
                      return ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: color,
                          radius: 7,
                        ),
                        label: Text(
                          '＋ ${p.name}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () async {
                          final jitterX =
                              0.44 + (p.name.hashCode.abs() % 13) * 0.01;
                          final jitterY =
                              0.44 + (p.brand.hashCode.abs() % 13) * 0.01;
                          await state.placeOrMovePerfumeOnShelf(
                            shelfId: activeShelf.id,
                            perfumeId: p.id,
                            x: jitterX,
                            y: jitterY,
                          );
                          if (mounted) {
                            setState(() {
                              _selectedIds = [p.id];
                              _selectedRoles = [];
                            });
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniBottleToken extends StatelessWidget {
  final Perfume perfume;
  final double scale;

  const _MiniBottleToken({
    required this.perfume,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final imgW = (30.0 * scale).clamp(16.0, 48.0);
    final imgH = (34.0 * scale).clamp(18.0, 54.0);
    final radius = (7.0 * scale).clamp(4.0, 12.0);
    final path = perfume.imagePath;
    if (path != null && path.isNotEmpty) {
      if (kIsWeb ||
          path.startsWith('http') ||
          path.startsWith('data:') ||
          path.startsWith('blob:')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: Image.network(
            path,
            width: imgW,
            height: imgH,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _miniGlass(context),
          ),
        );
      }
      final local = platform_img.buildLocalFileImage(
        path,
        width: imgW,
        height: imgH,
        borderRadius: radius,
      );
      if (local != null) return local;
    }
    return _miniGlass(context);
  }

  Widget _miniGlass(BuildContext context) {
    final liquid = AppColors.accordColor(perfume.primaryAccord);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: (11.0 * scale).clamp(6.0, 18.0),
          height: (6.0 * scale).clamp(3.0, 10.0),
          decoration: BoxDecoration(
            color: const Color(0xFFC8A45D),
            borderRadius: BorderRadius.circular((2.0 * scale).clamp(1.0, 4.0)),
          ),
        ),
        Container(
          width: (24.0 * scale).clamp(13.0, 38.0),
          height: (28.0 * scale).clamp(15.0, 44.0),
          decoration: BoxDecoration(
            color: liquid.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular((6.0 * scale).clamp(3.5, 10.0)),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.65),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            width: (14.0 * scale).clamp(7.0, 22.0),
            height: (9.0 * scale).clamp(4.5, 14.0),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.86),
              borderRadius:
                  BorderRadius.circular((2.0 * scale).clamp(1.0, 4.0)),
            ),
          ),
        ),
      ],
    );
  }
}

class _GpsChip extends StatelessWidget {
  final String label;
  final bool isAccent;

  const _GpsChip({required this.label, required this.isAccent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isAccent
            ? theme.colorScheme.primary
            : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isAccent
              ? theme.colorScheme.primary
              : theme.colorScheme.outline.withValues(alpha: 0.6),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isAccent
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _NeighborPill extends StatelessWidget {
  final String icon;
  final String label;

  const _NeighborPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        '$icon $label',
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _GuideLabel extends StatelessWidget {
  final String text;
  final bool onPhoto;
  final bool accent;

  const _GuideLabel({
    required this.text,
    required this.onPhoto,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: onPhoto
            ? Colors.black.withValues(alpha: 0.45)
            : theme.colorScheme.surface.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: accent ? FontWeight.w800 : FontWeight.w600,
          color: onPhoto
              ? Colors.white.withValues(alpha: 0.92)
              : accent
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurface.withValues(alpha: 0.62),
        ),
      ),
    );
  }
}

class _ClosetGuidesPainter extends CustomPainter {
  final Color lineColor;

  const _ClosetGuidesPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    void drawDashedLine(Offset start, Offset end) {
      const dash = 5.0;
      const gap = 5.0;
      final total = (end - start).distance;
      final dir = (end - start) / total;
      double dist = 0;
      while (dist < total) {
        final p1 = start + dir * dist;
        final p2 = start + dir * math.min(dist + dash, total);
        canvas.drawLine(p1, p2, paint);
        dist += dash + gap;
      }
    }

    // Soft 3-zone vertical guides (Left | Center | Right)
    drawDashedLine(
      Offset(size.width / 3, 24),
      Offset(size.width / 3, size.height - 22),
    );
    drawDashedLine(
      Offset(size.width * 2 / 3, 24),
      Offset(size.width * 2 / 3, size.height - 22),
    );
    // Soft mid-depth horizontal guide (Back / Front)
    drawDashedLine(
      Offset(12, size.height * 0.5),
      Offset(size.width - 12, size.height * 0.5),
    );
  }

  @override
  bool shouldRepaint(covariant _ClosetGuidesPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
