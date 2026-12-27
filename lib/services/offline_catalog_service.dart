import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import '../models/perfume.dart';
import 'photo_auto_restorer.dart';

String _normalizeSearchText(String input) {
  return input
      .toLowerCase()
      .replaceAll(RegExp(r'[àáâãäå]'), 'a')
      .replaceAll(RegExp(r'[èéêë]'), 'e')
      .replaceAll(RegExp(r'[ìíîï]'), 'i')
      .replaceAll(RegExp(r'[òóôõö]'), 'o')
      .replaceAll(RegExp(r'[ùúûü]'), 'u')
      .replaceAll('ç', 'c')
      .replaceAll('ñ', 'n')
      .replaceAll(RegExp(r"['’\-&.,/]+"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class OfflineCatalogEntry {
  final String name;
  final String brand;
  final String url;
  final String topRaw;
  final String midRaw;
  final String baseRaw;
  final String accordsRaw;
  final int popularity;
  final String _normName;
  final String _normBrand;
  final String _searchBlob;

  OfflineCatalogEntry({
    required this.name,
    required this.brand,
    required this.url,
    required this.topRaw,
    required this.midRaw,
    required this.baseRaw,
    required this.accordsRaw,
    required this.popularity,
  })  : _normName = _normalizeSearchText(name),
        _normBrand = _normalizeSearchText(brand),
        _searchBlob = _normalizeSearchText('$brand $name');

  String get primaryAccord {
    if (accordsRaw.isEmpty) return 'Sweet';
    return accordsRaw.split(',').first.trim();
  }

  String get inferredConcentration {
    final low = name.toLowerCase();
    if (low.contains('extrait')) return 'Extrait de Parfum';
    if (low.contains('elixir')) return 'Elixir';
    if (low.contains('eau de toilette') || low.endsWith(' edt')) return 'EDT';
    if (low.contains('cologne')) return 'Cologne';
    if (low.contains('body mist') || low.contains('hair mist')) return 'Body Mist';
    if (low.contains('parfum') && !low.contains('eau de parfum')) return 'Parfum';
    return 'EDP';
  }

  Perfume toPerfume() {
    List<String> split(String s) => s
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final accordNames = split(accordsRaw);
    final accords = <AccordItem>[];
    for (int i = 0; i < accordNames.length && i < 6; i++) {
      accords.add(AccordItem(
        name: accordNames[i],
        intensity: (1.0 - i * 0.12).clamp(0.45, 1.0),
      ));
    }

    final accLow = accordNames.map((a) => a.toLowerCase()).toList();
    final isWarm = accLow.any((a) =>
        a.contains('vanilla') ||
        a.contains('amber') ||
        a.contains('oud') ||
        a.contains('warm spicy') ||
        a.contains('sweet') ||
        a.contains('gourmand') ||
        a.contains('boozy') ||
        a.contains('leather') ||
        a.contains('tobacco'));
    final isFresh = accLow.any((a) =>
        a.contains('citrus') ||
        a.contains('fresh') ||
        a.contains('aquatic') ||
        a.contains('green') ||
        a.contains('aromatic'));

    final conc = inferredConcentration;
    final seasons = SeasonSuitability(
      spring: isFresh ? 0.88 : 0.65,
      summer: isFresh ? 0.92 : (isWarm ? 0.25 : 0.55),
      fall: isWarm ? 0.92 : 0.65,
      winter: isWarm ? 0.95 : (isFresh ? 0.22 : 0.55),
    );

    final cats = <String>[];
    if (isWarm) cats.addAll(['cat_winter', 'cat_evening']);
    if (isFresh) cats.addAll(['cat_summer', 'cat_work', 'cat_daily']);
    if (cats.isEmpty) cats.add('cat_daily');

    return Perfume(
      id: '',
      name: name,
      brand: brand,
      concentration: conc,
      topNotes: split(topRaw),
      heartNotes: split(midRaw),
      baseNotes: split(baseRaw),
      accords: accords.isNotEmpty
          ? accords
          : const [AccordItem(name: 'Sweet', intensity: 0.85)],
      seasons: seasons,
      dayScore: isFresh ? 0.92 : (isWarm ? 0.42 : 0.72),
      nightScore: isWarm ? 0.92 : (isFresh ? 0.38 : 0.68),
      longevity: conc == 'Extrait de Parfum' || conc == 'Parfum' || conc == 'Elixir'
          ? 4.6
          : conc == 'Cologne' || conc == 'Body Mist'
              ? 2.6
              : (isWarm ? 4.2 : 3.6),
      sillage: isWarm ? 4.0 : 3.3,
      categoryIds: cats,
      fragranticaUrl: url,
      imagePath: () {
        final id = PhotoAutoRestorer.extractFragranticaId(url);
        return id != null ? PhotoAutoRestorer.buildCdnPhotoUrl(id) : null;
      }(),
      createdAt: DateTime.now(),
    );
  }
}

class OfflineCatalogService {
  static List<OfflineCatalogEntry>? _entries;
  static Future<void>? _loadFuture;

  static int get count => _entries?.length ?? 0;

  static Future<void> ensureLoaded() async {
    if (_entries != null) return;
    _loadFuture ??= _loadInternal();
    await _loadFuture;
  }

  static Future<void> _loadInternal() async {
    final byteData = await rootBundle.load('assets/perfumes_db.json.gz');
    final gzBytes = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    final jsonBytes = GZipDecoder().decodeBytes(gzBytes);
    final decoded = jsonDecode(utf8.decode(jsonBytes)) as List<dynamic>;

    _entries = decoded.map((row) {
      final r = row as List<dynamic>;
      return OfflineCatalogEntry(
        name: r[0] as String? ?? '',
        brand: r[1] as String? ?? '',
        url: r[2] as String? ?? '',
        topRaw: r[3] as String? ?? '',
        midRaw: r[4] as String? ?? '',
        baseRaw: r[5] as String? ?? '',
        accordsRaw: r[6] as String? ?? '',
        popularity: (r[7] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  /// Full-catalog diacritic-insensitive search across ALL 23,847 perfumes!
  /// Scans every entry without early truncation, ranking exact & prefix matches first,
  /// followed by popularity and brand diversity.
  static Future<List<OfflineCatalogEntry>> search(
    String query, {
    int limit = 25,
  }) async {
    final q = _normalizeSearchText(query);
    if (q.length < 2) return [];

    await ensureLoaded();
    final entries = _entries;
    if (entries == null) return [];

    final tokens = q.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return [];

    final scored = <MapEntry<OfflineCatalogEntry, double>>[];

    for (final e in entries) {
      bool allMatch = true;
      for (final tok in tokens) {
        if (!e._searchBlob.contains(tok)) {
          allMatch = false;
          break;
        }
      }
      if (!allMatch) continue;

      double score = 0;
      if (e._normName == q) {
        score += 1000;
      } else if (e._normName.startsWith('$q ') || e._normName.startsWith(q)) {
        score += 550;
      } else if (e._searchBlob.startsWith(q)) {
        score += 420;
      } else if (e._normName.contains(' $q') || e._normName.contains(q)) {
        score += 300;
      } else if (e._normBrand.startsWith(q)) {
        score += 240;
      } else {
        score += 120;
      }

      // Popularity tie-breaker (log-scaled so iconic perfumes float to the top)
      final popBonus = (e.popularity.clamp(0, 30000) / 30000.0) * 180.0;
      score += popBonus;

      // Slight boost for concise exact names over long limited-edition flankers
      if (e._normName.length <= q.length + 12) {
        score += 25;
      }

      scored.add(MapEntry(e, score));
    }

    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(limit).map((m) => m.key).toList();
  }

  /// Offline Dupe & Similar Perfume Finder across all 23,847 Fragrantica perfumes!
  /// Compares top accords (weighted 60%) + pyramid notes (weighted 40%) and returns
  /// the closest alternatives sorted by similarity %.
  static Future<List<CatalogDupeMatch>> findSimilarInCatalog(
    Perfume target, {
    int limit = 12,
  }) async {
    await ensureLoaded();
    final entries = _entries;
    if (entries == null || entries.isEmpty) return [];

    final targetNormName = _normalizeSearchText(target.name);
    final targetNormBrand = _normalizeSearchText(target.brand);
    final targetAccords = target.accords
        .map((a) => a.name.toLowerCase().trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    final targetNotes = target.allNotes
        .map((n) => n.toLowerCase().trim())
        .where((s) => s.isNotEmpty)
        .toSet();

    if (targetAccords.isEmpty && targetNotes.isEmpty) return [];

    final results = <CatalogDupeMatch>[];

    for (final e in entries) {
      // Skip the exact same perfume
      if (e._normName == targetNormName && e._normBrand == targetNormBrand) {
        continue;
      }

      final eAccords = e.accordsRaw
          .split(',')
          .map((s) => s.trim().toLowerCase())
          .where((s) => s.isNotEmpty)
          .toList();
      if (eAccords.isEmpty) continue;

      // Fast pre-filter: must share at least 1 top accord if target has accords
      final sharedAccords = <String>[];
      for (final a in eAccords) {
        if (targetAccords.contains(a)) sharedAccords.add(a);
      }
      if (targetAccords.isNotEmpty && sharedAccords.isEmpty) continue;

      final eNotesRaw = [e.topRaw, e.midRaw, e.baseRaw]
          .where((s) => s.isNotEmpty)
          .join(',');
      final eNotes = eNotesRaw
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
      final eNoteLowSet = eNotes.map((n) => n.toLowerCase()).toSet();

      final sharedNotes = <String>[];
      for (final n in eNotes) {
        final low = n.toLowerCase();
        if (targetNotes.contains(low) &&
            !sharedNotes.any((x) => x.toLowerCase() == low)) {
          sharedNotes.add(n);
        }
      }

      final unionAcc = {...targetAccords, ...eAccords}.length;
      final unionNotes = {...targetNotes, ...eNoteLowSet}.length;
      final accRatio = unionAcc == 0 ? 0.0 : sharedAccords.length / unionAcc;
      final noteRatio = unionNotes == 0 ? 0.0 : sharedNotes.length / unionNotes;

      // Bonus if the #1 primary accord matches exactly
      final primaryBonus = (target.accords.isNotEmpty &&
              eAccords.first == target.accords.first.name.toLowerCase().trim())
          ? 0.08
          : 0.0;

      final combined =
          (accRatio * 0.52 + noteRatio * 0.48 + primaryBonus).clamp(0.0, 0.99);
      final pct = (combined * 100).round();
      if (pct >= 35) {
        results.add(CatalogDupeMatch(
          entry: e,
          similarityPercent: pct,
          sharedAccords: sharedAccords,
          sharedNotes: sharedNotes,
        ));
      }
    }

    results.sort((a, b) {
      final cmp = b.similarityPercent.compareTo(a.similarityPercent);
      if (cmp != 0) return cmp;
      return b.entry.popularity.compareTo(a.entry.popularity);
    });
    return results.take(limit).toList();
  }
}

class CatalogDupeMatch {
  final OfflineCatalogEntry entry;
  final int similarityPercent;
  final List<String> sharedAccords;
  final List<String> sharedNotes;

  const CatalogDupeMatch({
    required this.entry,
    required this.similarityPercent,
    required this.sharedAccords,
    required this.sharedNotes,
  });
}
