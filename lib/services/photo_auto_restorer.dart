import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../models/perfume.dart';
import '../widgets/platform_image_stub.dart'
    if (dart.library.io) '../widgets/platform_image_io.dart' as platform_img;
import 'offline_catalog_service.dart';

class RestoredPhotoMatch {
  final String imageUrl;
  final String? fragranticaUrl;

  const RestoredPhotoMatch({
    required this.imageUrl,
    this.fragranticaUrl,
  });
}

class BatchPhotoRestoreResult {
  final int scannedMissing;
  final int restoredCount;
  final List<Perfume> stillMissing;

  const BatchPhotoRestoreResult({
    required this.scannedMissing,
    required this.restoredCount,
    required this.stillMissing,
  });
}

/// 3-Tier Official Perfume Bottle Photo Auto-Restorer (100% Free, Zero API Keys):
/// 1) Extracts numeric ID directly from `perfume.fragranticaUrl` -> fimgs.net CDN
/// 2) Matches `name + brand` in the 23,800+ offline catalog -> fimgs.net CDN
/// 3) Live lookup via DuckDuckGo HTML (and optional Tavily key) for brand-new
///    2025/2026 releases without a saved URL!
class PhotoAutoRestorer {
  static final RegExp _fragranticaIdRe = RegExp(
    r'fragrantica\.com/perfume/[^/?#&"\s<>]+/[^/?#&"\s<>]+?-(\d+)\.html',
    caseSensitive: false,
  );
  static final RegExp _genericTailIdRe = RegExp(r'-(\d+)\.html', caseSensitive: false);

  static String? extractFragranticaId(String? url) {
    if (url == null || url.trim().isEmpty) return null;
    final m1 = _fragranticaIdRe.firstMatch(url);
    if (m1 != null) return m1.group(1);
    final m2 = _genericTailIdRe.firstMatch(url);
    return m2?.group(1);
  }

  static String buildCdnPhotoUrl(String fragranticaId) {
    return 'https://fimgs.net/mdimg/perfume/375x500.$fragranticaId.jpg';
  }

  static String buildFallbackCdnPhotoUrl(String fragranticaId) {
    return 'https://fimgs.net/mdimg/perfume/o.$fragranticaId.jpg';
  }

  /// Checks whether [perfume] currently has an accessible photo (HTTP/data URL,
  /// or an existing local file on disk — detects dead local paths after reinstall!).
  static Future<bool> hasValidPhoto(Perfume perfume) async {
    final path = perfume.imagePath?.trim();
    if (path == null || path.isEmpty) return false;
    if (path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('data:') ||
        path.startsWith('blob:')) {
      return true;
    }
    if (kIsWeb) return false;
    final bytes = await platform_img.readLocalFileBytes(path);
    return bytes != null && bytes.isNotEmpty;
  }

  static Future<String?> _verifyCdnId(String id) async {
    final primary = buildCdnPhotoUrl(id);
    if (kIsWeb) return primary;
    try {
      final res = await http
          .head(
            Uri.parse(primary),
            headers: const {'User-Agent': 'Mozilla/5.0'},
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return primary;
    } catch (_) {}

    final alt = buildFallbackCdnPhotoUrl(id);
    try {
      final res = await http
          .head(
            Uri.parse(alt),
            headers: const {'User-Agent': 'Mozilla/5.0'},
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return alt;
    } catch (_) {}
    return primary; // Still return CDN URL if device has transient HEAD issues
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r"['’\-&.,/]+"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static Future<RestoredPhotoMatch?> findBottlePhoto(
    Perfume perfume, {
    String tavilyApiKey = '',
  }) async {
    // TIER 1: Direct Fragrantica URL already saved on the perfume
    final directId = extractFragranticaId(perfume.fragranticaUrl);
    if (directId != null) {
      final img = await _verifyCdnId(directId);
      if (img != null) {
        return RestoredPhotoMatch(
          imageUrl: img,
          fragranticaUrl: perfume.fragranticaUrl,
        );
      }
    }

    // TIER 2: Instant lookup in our 23,800+ Offline Fragrantica Catalog
    try {
      await OfflineCatalogService.ensureLoaded();
      final normName = _norm(perfume.name);
      final normBrand = _norm(perfume.brand);
      final combinedQuery =
          normBrand.isNotEmpty ? '${perfume.brand} ${perfume.name}' : perfume.name;
      var hits = await OfflineCatalogService.search(combinedQuery, limit: 6);
      if (hits.isEmpty) {
        hits = await OfflineCatalogService.search(perfume.name, limit: 6);
      }

      OfflineCatalogEntry? best;
      for (final h in hits) {
        final hn = _norm(h.name);
        final hb = _norm(h.brand);
        final nameExact = hn == normName ||
            hn.contains(normName) ||
            normName.contains(hn);
        final brandOk = normBrand.isEmpty ||
            hb.contains(normBrand) ||
            normBrand.contains(hb) ||
            hb.split(' ').first == normBrand.split(' ').first;
        if (nameExact && brandOk) {
          best = h;
          break;
        }
      }

      if (best != null) {
        final id = extractFragranticaId(best.url);
        if (id != null) {
          final img = await _verifyCdnId(id);
          if (img != null) {
            return RestoredPhotoMatch(
              imageUrl: img,
              fragranticaUrl: best.url,
            );
          }
        }
      }
    } catch (_) {}

    // TIER 3A: Optional Tavily live search if configured
    if (tavilyApiKey.trim().isNotEmpty) {
      try {
        final res = await http
            .post(
              Uri.parse('https://api.tavily.com/search'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'api_key': tavilyApiKey.trim(),
                'query':
                    'site:fragrantica.com/perfume ${perfume.name} ${perfume.brand}',
                'max_results': 3,
              }),
            )
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final results = (data['results'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>();
          for (final r in results) {
            final url = (r['url'] ?? '').toString();
            final id = extractFragranticaId(url);
            if (id != null) {
              final img = await _verifyCdnId(id);
              if (img != null) {
                return RestoredPhotoMatch(imageUrl: img, fragranticaUrl: url);
              }
            }
          }
        }
      } catch (_) {}
    }

    // TIER 3B: Free live DuckDuckGo HTML Fragrantica ID lookup (works on Android!)
    if (!kIsWeb) {
      try {
        final q = Uri.encodeQueryComponent(
          'site:fragrantica.com/perfume ${perfume.name} ${perfume.brand}',
        );
        final res = await http
            .get(
              Uri.parse('https://html.duckduckgo.com/html/?q=$q'),
              headers: const {
                'User-Agent':
                    'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36',
              },
            )
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          String decodedBody = res.body;
          try {
            decodedBody = Uri.decodeFull(res.body);
          } catch (_) {
            decodedBody = res.body
                .replaceAll('%2F', '/')
                .replaceAll('%2f', '/')
                .replaceAll('%3A', ':')
                .replaceAll('%3a', ':');
          }
          final match = _fragranticaIdRe.firstMatch(decodedBody);
          if (match != null) {
            final id = match.group(1)!;
            final fullUrl = 'https://www.${match.group(0)!}';
            final img = await _verifyCdnId(id);
            if (img != null) {
              return RestoredPhotoMatch(
                imageUrl: img,
                fragranticaUrl: fullUrl,
              );
            }
          }
        }
      } catch (_) {}
    }

    return null;
  }
}
