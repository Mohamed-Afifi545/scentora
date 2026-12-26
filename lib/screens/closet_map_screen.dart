import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../widgets/freeform_closet_view.dart';

/// Full-screen interactive Freeform Closet Map — opened directly from:
/// - Wardrobe Shelf View's expand button
/// - Perfume Detail Screen ("📍 Locate in Closet")
/// - Layering Studio ("📍 Find Both Bottles in Closet")
class ClosetMapScreen extends StatefulWidget {
  final List<String> initialHighlightIds;
  final List<String> initialHighlightRoles;

  const ClosetMapScreen({
    super.key,
    this.initialHighlightIds = const [],
    this.initialHighlightRoles = const [],
  });

  @override
  State<ClosetMapScreen> createState() => _ClosetMapScreenState();
}

class _ClosetMapScreenState extends State<ClosetMapScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _isDragging = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final s = state.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('My Real Closet Map', 'خريطة دولابي الحرّة')),
      ),
      body: ListView(
        physics: _isDragging
            ? const NeverScrollableScrollPhysics()
            : const ClampingScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.t(
                  'Locate a bottle in your closet...',
                  'ابحث عن عطر عشان ينوّر مكانه في الدولاب...',
                ),
                prefixIcon: const Icon(Icons.my_location_rounded),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          FreeformClosetView(
            initialHighlightIds: widget.initialHighlightIds,
            initialHighlightRoles: widget.initialHighlightRoles,
            externalSearchQuery: _query,
            isFullScreen: true,
            onDragActiveChanged: (active) {
              if (_isDragging != active) {
                setState(() => _isDragging = active);
              }
            },
          ),
        ],
      ),
    );
  }
}
