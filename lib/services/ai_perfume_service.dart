import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../data/seed_data.dart';
import '../models/perfume.dart';

class AiPerfumeService {
  static const String _model = 'gemini-3.5-flash-lite';

  static String _schemaPrompt(List<PerfumeCategory> categories) {
    final catList = categories.map((c) => '${c.id} (${c.nameEn})').join(', ');
    return '''
Return a JSON object with a "matches" array containing ALL distinct matching perfumes across DIFFERENT brands/houses (up to 12 matches).
Format:
{
  "matches": [
    {
      "name": "Exact Perfume Name",
      "brand": "Perfume House / Brand",
      "concentration": "EDP | EDT | Parfum | Extrait de Parfum | Elixir | Cologne | Body Mist",
      "topNotes": ["Note 1", "Note 2"],
      "heartNotes": ["Note 1", "Note 2"],
      "baseNotes": ["Note 1", "Note 2"],
      "accords": [
        {"name": "Primary Accord", "intensity": 1.0},
        {"name": "Second Accord", "intensity": 0.85},
        {"name": "Third Accord", "intensity": 0.72},
        {"name": "Fourth Accord", "intensity": 0.60},
        {"name": "Fifth Accord", "intensity": 0.48}
      ],
      "seasons": {"spring": 0.6, "summer": 0.5, "fall": 0.8, "winter": 0.7},
      "dayScore": 0.6,
      "nightScore": 0.8,
      "longevity": 4.0,
      "sillage": 3.8,
      "categoryIds": ["pick 1 to 3 matching IDs from: $catList"],
      "fragranticaUrl": "https://www.fragrantica.com/search/?query=Brand+Name"
    }
  ]
}
''';
  }

  static Perfume _parsePerfume(
    Map<String, dynamic> map,
    String fallbackQuery,
    Set<String> validCatIds,
  ) {
    final catIds = ((map['categoryIds'] as List<dynamic>?) ?? [])
        .map((e) => e.toString())
        .where(validCatIds.contains)
        .toList();
    final conc = map['concentration']?.toString() ?? 'EDP';
    final accordsRaw = (map['accords'] as List<dynamic>?) ?? [];
    final accords = accordsRaw
        .map((e) => AccordItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final seasonsMap = map['seasons'] as Map<String, dynamic>?;

    return Perfume(
      id: '',
      name: (map['name']?.toString().trim().isNotEmpty ?? false)
          ? map['name'].toString().trim()
          : fallbackQuery.trim(),
      brand: map['brand']?.toString().trim() ?? '',
      concentration: SeedData.concentrations.contains(conc) ? conc : 'EDP',
      topNotes: ((map['topNotes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
      heartNotes: ((map['heartNotes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
      baseNotes: ((map['baseNotes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
      accords: accords.isNotEmpty
          ? accords
          : const [AccordItem(name: 'Amber', intensity: 0.9)],
      seasons: seasonsMap != null
          ? SeasonSuitability.fromJson(seasonsMap)
          : const SeasonSuitability(),
      dayScore: ((map['dayScore'] as num?)?.toDouble() ?? 0.6).clamp(0.0, 1.0),
      nightScore:
          ((map['nightScore'] as num?)?.toDouble() ?? 0.6).clamp(0.0, 1.0),
      longevity:
          ((map['longevity'] as num?)?.toDouble() ?? 3.8).clamp(1.0, 5.0),
      sillage: ((map['sillage'] as num?)?.toDouble() ?? 3.5).clamp(1.0, 5.0),
      categoryIds: catIds,
      fragranticaUrl: map['fragranticaUrl']?.toString() ?? '',
      createdAt: DateTime.now(),
    );
  }

  static dynamic _extractJson(String rawText) {
    final cleaned = rawText
        .replaceAll(RegExp(r'```json\s*', caseSensitive: false), '')
        .replaceAll('```', '')
        .trim();
    try {
      return jsonDecode(cleaned);
    } catch (_) {
      final firstBrace = cleaned.indexOf('{');
      final lastBrace = cleaned.lastIndexOf('}');
      if (firstBrace != -1 && lastBrace > firstBrace) {
        return jsonDecode(cleaned.substring(firstBrace, lastBrace + 1));
      }
      throw Exception('Could not parse AI JSON response');
    }
  }

  static Future<List<Perfume>> _callGemini({
    required String apiKey,
    required List<Map<String, dynamic>> parts,
    required String fallbackQuery,
    required List<PerfumeCategory> categories,
    bool useSearchGrounding = false,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw Exception('Missing Gemini API key');
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=${Uri.encodeQueryComponent(apiKey.trim())}',
    );

    final payload = <String, dynamic>{
      'contents': [
        {'parts': parts}
      ],
      'generationConfig': <String, dynamic>{
        'temperature': 0.45,
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'matches': {
              'type': 'ARRAY',
              'items': {
                'type': 'OBJECT',
                'properties': {
                  'name': {'type': 'STRING'},
                  'brand': {'type': 'STRING'},
                  'concentration': {'type': 'STRING'},
                  'topNotes': {
                    'type': 'ARRAY',
                    'items': {'type': 'STRING'}
                  },
                  'heartNotes': {
                    'type': 'ARRAY',
                    'items': {'type': 'STRING'}
                  },
                  'baseNotes': {
                    'type': 'ARRAY',
                    'items': {'type': 'STRING'}
                  },
                  'accords': {
                    'type': 'ARRAY',
                    'items': {
                      'type': 'OBJECT',
                      'properties': {
                        'name': {'type': 'STRING'},
                        'intensity': {'type': 'NUMBER'},
                      },
                      'required': ['name', 'intensity'],
                    }
                  },
                  'seasons': {
                    'type': 'OBJECT',
                    'properties': {
                      'spring': {'type': 'NUMBER'},
                      'summer': {'type': 'NUMBER'},
                      'fall': {'type': 'NUMBER'},
                      'winter': {'type': 'NUMBER'},
                    }
                  },
                  'dayScore': {'type': 'NUMBER'},
                  'nightScore': {'type': 'NUMBER'},
                  'longevity': {'type': 'NUMBER'},
                  'sillage': {'type': 'NUMBER'},
                  'categoryIds': {
                    'type': 'ARRAY',
                    'items': {'type': 'STRING'}
                  },
                  'fragranticaUrl': {'type': 'STRING'},
                },
                'required': ['name', 'brand', 'topNotes', 'heartNotes', 'baseNotes', 'accords'],
              }
            }
          },
          'required': ['matches'],
        },
      },
    };

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      if (useSearchGrounding &&
          (response.statusCode == 400 ||
              response.statusCode == 403 ||
              response.statusCode == 429)) {
        return _callGemini(
          apiKey: apiKey,
          parts: parts,
          fallbackQuery: fallbackQuery,
          categories: categories,
          useSearchGrounding: false,
        );
      }
      String message = 'HTTP ${response.statusCode}';
      try {
        final err = jsonDecode(response.body) as Map<String, dynamic>;
        message = (err['error']?['message'] as String?) ?? message;
      } catch (_) {}
      throw Exception(message);
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final rawParts =
        (body['candidates']?[0]?['content']?['parts'] as List<dynamic>?) ?? [];
    final rawText = rawParts
        .map((p) => (p as Map<String, dynamic>)['text']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .join('\n')
        .trim();
    if (rawText.isEmpty) {
      throw Exception('Empty AI response');
    }

    final decoded = _extractJson(rawText);
    final List<dynamic> rawList;
    if (decoded is Map<String, dynamic> && decoded['matches'] is List) {
      rawList = decoded['matches'] as List<dynamic>;
    } else if (decoded is List) {
      rawList = decoded;
    } else {
      rawList = [decoded];
    }

    final validCatIds = categories.map((c) => c.id).toSet();
    return rawList
        .whereType<Map<String, dynamic>>()
        .map((m) => _parsePerfume(m, fallbackQuery, validCatIds))
        .toList();
  }

  /// Calls Tavily REST API (free tier: 1,000 searches/month) to fetch live web
  /// snippets for brand-new 2024-2026 perfumes before Gemini structures them.
  static Future<String> _fetchTavilyContext(String query, String tavilyApiKey) async {
    if (tavilyApiKey.trim().isEmpty) return '';
    try {
      final res = await http
          .post(
            Uri.parse('https://api.tavily.com/search'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'api_key': tavilyApiKey.trim(),
              'query': '$query perfume fragrantica "main accords" "top notes" "base notes"',
              'search_depth': 'advanced',
              'max_results': 8,
              'include_answer': true,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (res.statusCode != 200) return '';
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final buf = StringBuffer();
      final answer = data['answer']?.toString().trim() ?? '';
      if (answer.isNotEmpty) {
        buf.writeln('Live Summary: $answer');
      }
      final results = (data['results'] as List<dynamic>?) ?? [];
      for (final r in results.whereType<Map<String, dynamic>>()) {
        final title = r['title']?.toString().trim() ?? '';
        final url = r['url']?.toString().trim() ?? '';
        final content = r['content']?.toString().trim() ?? '';
        buf.writeln('- Title: $title | URL: $url | Info: ${content.length > 900 ? content.substring(0, 900) : content}');
      }
      return buf.toString().trim();
    } catch (_) {
      return '';
    }
  }

  /// Searches by perfume name, flanker phrase, OR note query (e.g. "vanilla note")
  /// and ALWAYS returns 8–10 diverse real matches across different brands/houses.
  /// When [tavilyApiKey] is set, performs live web search FIRST so 2025/2026 releases appear at the top!
  static Future<List<Perfume>> searchPerfumes({
    required String query,
    required String apiKey,
    required List<PerfumeCategory> categories,
    String tavilyApiKey = '',
  }) async {
    final liveContext = await _fetchTavilyContext(query, tavilyApiKey);
    final liveSection = liveContext.isNotEmpty
        ? '''
LIVE WEB SEARCH RESULTS FOR "$query" (HIGHEST PRIORITY — INCLUDE ALL REAL PERFUMES FOUND HERE FIRST WITH THEIR EXACT NOTES & FRAGRANTICA URLS):
$liveContext

'''
        : '';

    final prompt = '''
You are a master perfumer and comprehensive Fragrantica database expert.
The user searched for: "$query".

$liveSection
MANDATORY RULES (FOLLOW STRICTLY):
1. YOU MUST RETURN AT LEAST 8 AND UP TO 10 DISTINCT REAL PERFUMES in the "matches" array. NEVER return only 1 perfume!
2. If LIVE WEB SEARCH RESULTS are provided above, place the exact matching perfume(s) found in the live results FIRST (e.g. brand-new 2024–2026 releases like "La Vie Est Belle Vanille Nude" by Lancôme with exact notes from the live results), followed by other matching perfumes across different brands.
3. Handle BOTH kinds of searches:
   - If "$query" is a perfume name or flanker (e.g. "Vanille Nude", "Libre", "Yara", "Oud"), return matching standalone perfumes AND flankers across ALL different perfume houses worldwide (designer, niche, indie, and Middle Eastern/Arabian houses like Lattafa, Kayali, Paris Corner, Lancôme, Dior, YSL, MFK, Kilian, etc.).
   - If "$query" is a note or scent family query (e.g. "vanilla note", "rose oud", "sweet strawberry"), return 8–10 iconic, beloved perfumes across DIFFERENT brands that prominently feature that note!
4. Maximize BRAND DIVERSITY: include different perfume houses in the list so the user can choose the exact one they want.
5. STRICT ACCORD ACCURACY: For EVERY perfume, list its 4 to 6 REAL Fragrantica Main Accords strictly in descending order of prominence (matching Fragrantica and the perfume's actual Top/Heart/Base notes — NEVER invent unrelated accords!). Use clean stepped bar lengths (1.0, 0.88, 0.76, 0.64, 0.54, 0.46) strictly reflecting order from strongest to weakest.
6. Also provide accurate topNotes, heartNotes, baseNotes, realistic seasons (0.1–1.0), dayScore, nightScore, longevity (1.0–5.0), sillage (1.0–5.0), and categoryIds.
${_schemaPrompt(categories)}
''';
    return _callGemini(
      apiKey: apiKey,
      parts: [
        {'text': prompt}
      ],
      fallbackQuery: query,
      categories: categories,
      useSearchGrounding: false,
    );
  }

  /// Identifies a perfume from bottle photo bytes using Gemini Vision (works on Android & Web).
  static Future<List<Perfume>> identifyFromPhotoBytes({
    required Uint8List bytes,
    required String filename,
    required String apiKey,
    required List<PerfumeCategory> categories,
  }) async {
    final base64Image = base64Encode(bytes);
    final lower = filename.toLowerCase();
    final mimeType = lower.endsWith('.png')
        ? 'image/png'
        : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';

    final prompt = '''
You are a master perfumer and Fragrantica expert with sharp visual recognition.
Carefully inspect this perfume bottle photo (label text, logo, bottle shape, cap, color, concentration).
Identify the exact perfume. If the bottle could be one of 2-3 close flankers (e.g. EDP vs Parfum vs Intense), return them ranked from most likely to least likely (up to 4 matches).
${_schemaPrompt(categories)}
''';
    return _callGemini(
      apiKey: apiKey,
      parts: [
        {'text': prompt},
        {
          'inlineData': {
            'mimeType': mimeType,
            'data': base64Image,
          }
        }
      ],
      fallbackQuery: '',
      categories: categories,
    );
  }
}
