import 'package:http/http.dart' as http;
import '../data/seed_data.dart';
import '../models/perfume.dart';

class ParsedPerfumeDraft {
  final String name;
  final String brand;
  final String concentration;
  final List<String> topNotes;
  final List<String> heartNotes;
  final List<String> baseNotes;
  final List<AccordItem> accords;
  final SeasonSuitability? seasons;
  final double? dayScore;
  final double? nightScore;
  final double? longevity;
  final double? sillage;
  final List<String> suggestedCategoryIds;
  final String url;

  const ParsedPerfumeDraft({
    this.name = '',
    this.brand = '',
    this.concentration = 'EDP',
    this.topNotes = const [],
    this.heartNotes = const [],
    this.baseNotes = const [],
    this.accords = const [],
    this.seasons,
    this.dayScore,
    this.nightScore,
    this.longevity,
    this.sillage,
    this.suggestedCategoryIds = const [],
    this.url = '',
  });

  int get totalNotesCount =>
      topNotes.length + heartNotes.length + baseNotes.length;
}

class PerfumeParser {
  static const List<String> _knownBrands = [
    'Maison Francis Kurkdjian',
    'Yves Saint Laurent',
    'Parfums de Marly',
    'Carolina Herrera',
    'Narciso Rodriguez',
    'Giardini Di Toscana',
    'Jean Paul Gaultier',
    'Dolce & Gabbana',
    'Dolce&Gabbana',
    'Giorgio Armani',
    'Jo Malone London',
    'Jo Malone',
    'Abdul Samad Al Qurashi',
    'Ibraheem AlQurashi',
    'Ibrahim Al Qurashi',
    'Ahmed Al Maghribi',
    'Bath & Body Works',
    "Victoria's Secret",
    'Sol de Janeiro',
    'The 7 Virtues',
    'Lattafa Perfumes',
    'Maison Alhambra',
    'Swiss Arabian',
    'Arabian Oud',
    'Al Haramain',
    'Paco Rabanne',
    'Viktor&Rolf',
    'Marc Jacobs',
    'Ariana Grande',
    'Billie Eilish',
    'Frederic Malle',
    'Initio Parfums Prives',
    'BDK Parfums',
    'Memo Paris',
    'Ex Nihilo',
    'By Kilian',
    'Tom Ford',
    'Le Labo',
    'Lancôme',
    'Lancome',
    'Christian Dior',
    'Dior',
    'Chanel',
    'Guerlain',
    'Givenchy',
    'Mugler',
    'Versace',
    'Valentino',
    'Burberry',
    'Prada',
    'Gucci',
    'Hermès',
    'Hermes',
    'Bvlgari',
    'Chloé',
    'Chloe',
    'Xerjoff',
    'Creed',
    'Byredo',
    'Diptyque',
    'Nishane',
    'Mancera',
    'Montale',
    'Amouage',
    'Kayali',
    'Lattafa',
    'Armaf',
    'Rasasi',
    'Afnan',
    'Ajmal',
    'Gissah',
    'Reef',
    'Zara',
    'Kilian',
    'Rabanne',
    'Armani',
    'YSL',
    'MFK',
  ];

  static const Map<String, List<String>> _noteAccordHints = {
    'Vanilla': ['vanilla', 'tonka', 'coumarin', 'فانيليا', 'تونكا'],
    'Amber': ['amber', 'amberwood', 'ambergris', 'benzoin', 'labdanum', 'عنبر'],
    'Oud': ['oud', 'agarwood', 'عود'],
    'Rose': ['rose', 'damask', 'turkish rose', 'bulgarian rose', 'ورد'],
    'White Floral': ['jasmine', 'tuberose', 'orange blossom', 'neroli', 'gardenia', 'ylang', 'ياسمين', 'زهر البرتقال'],
    'Floral': ['peony', 'iris', 'violet', 'orchid', 'magnolia', 'freesia', 'lily', 'زهور', 'سوسن', 'بنفسج'],
    'Citrus': ['bergamot', 'lemon', 'mandarin', 'orange', 'grapefruit', 'lime', 'yuzu', 'برغموت', 'ليمون', 'برتقال'],
    'Woody': ['sandalwood', 'cedar', 'vetiver', 'cashmeran', 'birch', 'oak', 'wood', 'خشب', 'صندل', 'أرز'],
    'Musk': ['musk', 'white musk', 'ambrette', 'مسك'],
    'Sweet': ['praline', 'caramel', 'sugar', 'honey', 'chocolate', 'cacao', 'dates', 'candy', 'syrup', 'marshmallow', 'cotton candy', 'whipped cream', 'toffee', 'gourmand', 'كراميل', 'عسل', 'سكر', 'برالين', 'حلوى'],
    'Warm Spicy': ['cinnamon', 'cardamom', 'nutmeg', 'clove', 'saffron', 'ginger', 'قرفة', 'هيل', 'زعفران'],
    'Fresh Spicy': ['pink pepper', 'black pepper', 'pepper', 'coriander', 'فلفل'],
    'Aromatic': ['lavender', 'sage', 'rosemary', 'mint', 'basil', 'لافندر', 'خزامى', 'نعناع'],
    'Fruity': ['pear', 'peach', 'cherry', 'litchi', 'lychee', 'apple', 'pineapple', 'plum', 'berry', 'strawberry', 'raspberry', 'blackberry', 'blueberry', 'currant', 'black currant', 'quince', 'coconut', 'mango', 'passionfruit', 'guava', 'watermelon', 'apricot', 'fig', 'fruity', 'خوخ', 'كرز', 'كمثرى', 'توت', 'فراولة'],
    'Aquatic': ['sea salt', 'marine', 'water', 'aquatic', 'algae', 'ozonic', 'ملح البحر', 'بحري'],
    'Coffee': ['coffee', 'espresso', 'قهوة'],
    'Patchouli': ['patchouli', 'oakmoss', 'moss', 'باتشولي'],
    'Leather': ['leather', 'suede', 'جلد'],
    'Smoky': ['incense', 'smoke', 'tobacco', 'myrrh', 'بخور', 'تبغ'],
    'Almond': ['almond', 'pistachio', 'hazelnut', 'لوز', 'فستق'],
    'Boozy': ['cognac', 'rum', 'whiskey', 'liqueur', 'كونياك'],
  };

  static List<String> _cleanNotes(String raw) {
    final parts = raw
        .replaceAll(RegExp(r'\band\b', caseSensitive: false), ',')
        .replaceAll(' و ', ',')
        .replaceAll('،', ',')
        .split(RegExp(r'[,;•|/\n]+'));
    final seen = <String>{};
    final out = <String>[];
    for (final p in parts) {
      final cleaned = p
          .replaceFirst(RegExp(r'^(is|are|:|-|\*|هي|هو)\s*', caseSensitive: false), '')
          .replaceFirst(RegExp(r'[.،]+$'), '')
          .trim();
      if (cleaned.length >= 2 &&
          cleaned.length <= 45 &&
          !RegExp(r'^(notes?|perfume|fragrance|read more|vote|votes|\d+)$', caseSensitive: false)
              .hasMatch(cleaned)) {
        final key = cleaned.toLowerCase();
        if (seen.add(key)) out.add(cleaned);
      }
    }
    return out;
  }

  static String _stripNoiseFromTitle(String s) {
    return s
        .replaceAll(RegExp(r'\s*[-|–—]\s*(Fragrantica|Parfumo|Sephora|Ulta).*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+for\s+(women and men|women|men)\b.*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+(للنساء والرجال|للنساء|للرجال|عطر).*$'), '')
        .trim();
  }

  static (String, String) _splitNameAndBrand(String rawLine) {
    final clean = _stripNoiseFromTitle(rawLine);
    if (clean.isEmpty) return ('', '');

    // Pattern 1: "Perfume Name by Brand"
    final byMatch = RegExp(r'^(.+?)\s+by\s+(.+)$', caseSensitive: false).firstMatch(clean);
    if (byMatch != null) {
      return (byMatch.group(1)!.trim(), byMatch.group(2)!.trim());
    }

    // Pattern 2: Check against known perfume brands anywhere in the line
    final lower = clean.toLowerCase();
    for (final b in _knownBrands) {
      final bLow = b.toLowerCase();
      final idx = lower.indexOf(bLow);
      if (idx != -1) {
        final before = clean.substring(0, idx).trim().replaceAll(RegExp(r'[-–—|:,]+$'), '').trim();
        final after = clean.substring(idx + b.length).trim().replaceAll(RegExp(r'^[-–—|:,]+'), '').trim();
        final perfumeName = before.isNotEmpty ? before : after;
        return (perfumeName, b);
      }
    }

    // Pattern 3: "Brand - Perfume Name" or "Perfume Name - Brand"
    final dashParts = clean.split(RegExp(r'\s*[-–—|]\s*'));
    if (dashParts.length >= 2) {
      return (dashParts[0].trim(), dashParts[1].trim());
    }

    return (clean, '');
  }

  static List<AccordItem> inferAccordsFromNotes({
    required List<String> topNotes,
    required List<String> heartNotes,
    required List<String> baseNotes,
    String extraText = '',
  }) {
    final weightedSources = <MapEntry<String, int>>[
      ...topNotes.map((n) => MapEntry(n.toLowerCase(), 3)),
      ...heartNotes.map((n) => MapEntry(n.toLowerCase(), 3)),
      ...baseNotes.map((n) => MapEntry(n.toLowerCase(), 2)),
      if (extraText.isNotEmpty) MapEntry(extraText.toLowerCase(), 1),
    ];
    final scores = <String, int>{};
    _noteAccordHints.forEach((acc, kws) {
      for (final entry in weightedSources) {
        for (final kw in kws) {
          if (entry.key.contains(kw)) {
            scores[acc] = (scores[acc] ?? 0) + entry.value;
            break;
          }
        }
      }
    });
    final sorted = scores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final out = <AccordItem>[];
    for (int i = 0; i < sorted.length && i < 5; i++) {
      out.add(AccordItem(
        name: sorted[i].key,
        intensity: (1.0 - i * 0.12).clamp(0.48, 1.0),
      ));
    }
    return out;
  }

  /// Parses full copied perfume pages (English & Arabic Fragrantica, Parfumo, brand sites, or plain notes).
  static ParsedPerfumeDraft parseFromText(
    String rawText, {
    String title = '',
    String description = '',
    String url = '',
  }) {
    final text = rawText.replaceAll('\r', '').trim();
    final combined = '$title\n$description\n$text';

    // Detect URL inside pasted text if url wasn't explicitly passed
    String resolvedUrl = url.trim();
    if (resolvedUrl.isEmpty) {
      final urlInText = RegExp(r'https?://[^\s]+', caseSensitive: false).firstMatch(text);
      if (urlInText != null) resolvedUrl = urlInText.group(0)!;
    }

    // 1. Concentration
    String concentration = 'EDP';
    if (RegExp(r'\bextrait de parfum\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Extrait de Parfum';
    } else if (RegExp(r'\belixir\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Elixir';
    } else if (RegExp(r'\beau de toilette\b|\bEDT\b').hasMatch(combined)) {
      concentration = 'EDT';
    } else if (RegExp(r'\bcologne\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Cologne';
    } else if (RegExp(r'\bbody mist\b|\bhair mist\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Body Mist';
    } else if (RegExp(r'\bbody lotion\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Body Lotion';
    } else if (RegExp(r'\bperfume oil\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Perfume Oil';
    } else if (RegExp(r'\bparfum\b', caseSensitive: false).hasMatch(combined) &&
        !RegExp(r'\beau de parfum\b', caseSensitive: false).hasMatch(combined)) {
      concentration = 'Parfum';
    }

    // 2. Name & Brand (multiple robust strategies!)
    String name = '';
    String brand = '';

    // Strategy A: Fragrantica description sentence ("X by Y is a/an ... fragrance")
    // Fixed: matches BOTH "is a" AND "is an", anywhere in text!
    final fragSent = RegExp(
      r'([A-Z0-9][^.\n!?]{1,70}?)\s+by\s+([A-Z][^.\n!?]{1,45}?)\s+is\s+an?\s+[^.\n]{2,50}\bfragrance\b',
    ).firstMatch(combined);
    if (fragSent != null) {
      name = fragSent.group(1)!.trim();
      brand = fragSent.group(2)!.trim();
    }

    // Strategy B: Fragrantica page header ("Perfume Name Brand for women/men")
    if (name.isEmpty || brand.isEmpty) {
      final headerMatch = RegExp(
        r'^([^\n]{3,95}?)\s+for\s+(?:women and men|women|men)\b',
        caseSensitive: false,
        multiLine: true,
      ).firstMatch(combined);
      if (headerMatch != null) {
        final (n, b) = _splitNameAndBrand(headerMatch.group(1)!);
        if (name.isEmpty && n.isNotEmpty) name = n;
        if (brand.isEmpty && b.isNotEmpty) brand = b;
      }
    }

    // Strategy C: Arabic Fragrantica header ("... عطر ... للنساء/للرجال")
    if (name.isEmpty || brand.isEmpty) {
      final arHeader = RegExp(
        r'^([^\n]{3,95}?)\s+(?:عطر\s+)?(?:للنساء والرجال|للنساء|للرجال)',
        multiLine: true,
      ).firstMatch(combined);
      if (arHeader != null) {
        final (n, b) = _splitNameAndBrand(arHeader.group(1)!);
        if (name.isEmpty && n.isNotEmpty) name = n;
        if (brand.isEmpty && b.isNotEmpty) brand = b;
      }
    }

    // Strategy D: Explicit page title or first meaningful non-navigation lines
    if (name.isEmpty || brand.isEmpty) {
      final candidateLines = <String>[
        if (title.isNotEmpty) title,
        ...text
            .split('\n')
            .map((l) => l.trim())
            .where((l) =>
                l.length >= 3 &&
                l.length <= 95 &&
                !RegExp(
                  r'^(https?://|search|login|register|perfumes|news|notes|noses|club|about|fragrantica|parfumo|main accords|top notes|middle notes|heart notes|base notes|read about|vote|\d)',
                  caseSensitive: false,
                ).hasMatch(l))
            .take(8),
      ];

      for (final line in candidateLines) {
        final (n, b) = _splitNameAndBrand(line);
        if (b.isNotEmpty) {
          if (name.isEmpty && n.isNotEmpty) name = n;
          if (brand.isEmpty) brand = b;
          break;
        }
      }

      // If still no brand found, at least grab the first clean title line as Name
      if (name.isEmpty && candidateLines.isNotEmpty) {
        name = _stripNoiseFromTitle(candidateLines.first);
      }
    }

    // Strategy E: URL path fallback (/perfume/Brand/Perfume-Name-12345.html)
    if (resolvedUrl.isNotEmpty) {
      final fragUrl = RegExp(
        r'fragrantica\.[^/]+/perfume/([^/]+)/([^/?#]+?)(?:-\d+)?\.html',
        caseSensitive: false,
      ).firstMatch(resolvedUrl);
      final parfumoUrl = RegExp(
        r'parfumo\.[^/]+/Perfumes/([^/]+)/([^/?#]+)',
        caseSensitive: false,
      ).firstMatch(resolvedUrl);
      if (fragUrl != null) {
        if (brand.isEmpty) brand = Uri.decodeComponent(fragUrl.group(1)!).replaceAll('-', ' ');
        if (name.isEmpty) name = Uri.decodeComponent(fragUrl.group(2)!).replaceAll('-', ' ');
      } else if (parfumoUrl != null) {
        if (brand.isEmpty) brand = Uri.decodeComponent(parfumoUrl.group(1)!).replaceAll(RegExp(r'[-_]'), ' ');
        if (name.isEmpty) name = Uri.decodeComponent(parfumoUrl.group(2)!).replaceAll(RegExp(r'[-_]'), ' ');
      }
    }

    // Strategy F: Scan entire text for any known brand if brand is still empty
    if (brand.isEmpty) {
      final textLower = combined.toLowerCase();
      for (final b in _knownBrands) {
        if (RegExp('\\b${RegExp.escape(b.toLowerCase())}\\b').hasMatch(textLower)) {
          brand = b;
          break;
        }
      }
    }

    // 3. Notes Pyramid
    List<String> topNotes = [];
    List<String> heartNotes = [];
    List<String> baseNotes = [];

    final topM = RegExp(r'top notes?\s*(?:are|is|:)\s*([^;.\n]+)', caseSensitive: false).firstMatch(combined);
    final midM = RegExp(r'(?:middle|heart) notes?\s*(?:are|is|:)\s*([^;.\n]+)', caseSensitive: false).firstMatch(combined);
    final baseM = RegExp(r'base notes?\s*(?:are|is|:)\s*([^;.\n]+)', caseSensitive: false).firstMatch(combined);

    if (topM != null) topNotes = _cleanNotes(topM.group(1)!);
    if (midM != null) heartNotes = _cleanNotes(midM.group(1)!);
    if (baseM != null) baseNotes = _cleanNotes(baseM.group(1)!);

    if (topNotes.isEmpty || heartNotes.isEmpty || baseNotes.isEmpty) {
      final topAr = RegExp(r'(?:إفتتاحية|افتتاحية|مقدمة)\s+العطر\s*:?\s*([^؛;.\n]+)').firstMatch(combined);
      final midAr = RegExp(r'قلب\s+العطر\s*:?\s*([^؛;.\n]+)').firstMatch(combined);
      final baseAr = RegExp(r'قاعدة\s+العطر\s*:?\s*([^؛;.\n]+)').firstMatch(combined);
      if (topNotes.isEmpty && topAr != null) topNotes = _cleanNotes(topAr.group(1)!);
      if (heartNotes.isEmpty && midAr != null) heartNotes = _cleanNotes(midAr.group(1)!);
      if (baseNotes.isEmpty && baseAr != null) baseNotes = _cleanNotes(baseAr.group(1)!);
    }

    if (topNotes.isEmpty || heartNotes.isEmpty || baseNotes.isEmpty) {
      final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
      String? mode;
      final vTop = <String>[];
      final vMid = <String>[];
      final vBase = <String>[];
      for (final line in lines) {
        if (RegExp(r'^(top notes?:?|(?:إفتتاحية|افتتاحية|مقدمة)\s+العطر:?)$', caseSensitive: false).hasMatch(line)) {
          mode = 'top';
          continue;
        }
        if (RegExp(r'^((?:middle|heart) notes?:?|قلب\s+العطر:?)$', caseSensitive: false).hasMatch(line)) {
          mode = 'heart';
          continue;
        }
        if (RegExp(r'^(base notes?:?|قاعدة\s+العطر:?)$', caseSensitive: false).hasMatch(line)) {
          mode = 'base';
          continue;
        }
        if (RegExp(r'^(main accords|perfume pyramid|longevity|sillage|pros|cons|reviews?|similar|reminds me)', caseSensitive: false).hasMatch(line)) {
          mode = null;
          continue;
        }
        if (mode != null && line.length >= 2 && line.length <= 40 && !RegExp(r'^\d+$').hasMatch(line)) {
          if (mode == 'top' && vTop.length < 8) vTop.add(line);
          if (mode == 'heart' && vMid.length < 8) vMid.add(line);
          if (mode == 'base' && vBase.length < 8) vBase.add(line);
        }
      }
      if (topNotes.isEmpty && vTop.isNotEmpty) topNotes = vTop;
      if (heartNotes.isEmpty && vMid.isNotEmpty) heartNotes = vMid;
      if (baseNotes.isEmpty && vBase.isNotEmpty) baseNotes = vBase;
    }

    if (topNotes.isEmpty && heartNotes.isEmpty && baseNotes.isEmpty && text.isNotEmpty && !text.startsWith('http')) {
      final fallbackNotes = _cleanNotes(text).take(10).toList();
      if (fallbackNotes.isNotEmpty) heartNotes = fallbackNotes;
    }

    // 4. Main Accords
    final accords = <AccordItem>[];
    final accordsBlock = RegExp(r'main accords\s*\n([\s\S]{5,400})', caseSensitive: false).firstMatch(text);
    if (accordsBlock != null) {
      for (final line in accordsBlock.group(1)!.split('\n').map((l) => l.trim())) {
        if (line.isEmpty) continue;
        final matched = SeedData.commonAccords.where((a) => a.toLowerCase() == line.toLowerCase()).toList();
        if (matched.isNotEmpty && !accords.any((x) => x.name == matched.first)) {
          accords.add(AccordItem(
            name: matched.first,
            intensity: (1.0 - accords.length * 0.11).clamp(0.45, 1.0),
          ));
        }
        if (accords.length >= 6) break;
      }
    }

    if (accords.isEmpty) {
      final allLower = [...topNotes, ...heartNotes, ...baseNotes, text].join(' ').toLowerCase();
      final scores = <String, int>{};
      _noteAccordHints.forEach((acc, kws) {
        for (final kw in kws) {
          if (allLower.contains(kw)) scores[acc] = (scores[acc] ?? 0) + 1;
        }
      });
      final sorted = scores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      for (int i = 0; i < sorted.length && i < 5; i++) {
        accords.add(AccordItem(
          name: sorted[i].key,
          intensity: (1.0 - i * 0.12).clamp(0.48, 1.0),
        ));
      }
    }

    // 5. Parse REAL "WHEN TO WEAR" vote counts if present (e.g. winter 55, spring 28, summer 12, fall 39, day 29, night 50)
    int? readWearVotes(String pattern) {
      final m = RegExp('(?:^|\\s)(?:$pattern)\\s+(\\d{1,6})(?:\\s|\$)', caseSensitive: false)
          .firstMatch(combined);
      return m != null ? int.tryParse(m.group(1)!) : null;
    }

    final wWinter = readWearVotes('winter|الشتاء');
    final wSpring = readWearVotes('spring|الربيع');
    final wSummer = readWearVotes('summer|الصيف');
    final wFall = readWearVotes('fall|autumn|الخريف');
    final wDay = readWearVotes('day|نهار|النهار');
    final wNight = readWearVotes('night|ليل|الليل');

    final wearList = [wWinter, wSpring, wSummer, wFall, wDay, wNight].whereType<int>().toList();
    final maxWear = wearList.length >= 2
        ? wearList.reduce((a, b) => a > b ? a : b)
        : 0;

    // Smart Season, Day/Night, Performance & Category Inference (real votes first, accord fallback second)
    final accNames = accords.map((a) => a.name.toLowerCase()).toList();
    final isWarmCozy = accNames.any((a) =>
        a.contains('vanilla') ||
        a.contains('amber') ||
        a.contains('oud') ||
        a.contains('warm spicy') ||
        a.contains('sweet') ||
        a.contains('gourmand') ||
        a.contains('boozy') ||
        a.contains('leather'));
    final isFreshLight = accNames.any((a) =>
        a.contains('citrus') ||
        a.contains('fresh') ||
        a.contains('aquatic') ||
        a.contains('green') ||
        a.contains('aromatic'));

    double normVote(int? v, double fallback) {
      if (maxWear > 0 && v != null) {
        return (v / maxWear).clamp(0.05, 1.0);
      }
      return fallback;
    }

    final seasons = SeasonSuitability(
      spring: normVote(wSpring, isFreshLight ? 0.85 : 0.65),
      summer: normVote(wSummer, isFreshLight ? 0.90 : (isWarmCozy ? 0.25 : 0.55)),
      fall: normVote(wFall, isWarmCozy ? 0.90 : 0.65),
      winter: normVote(wWinter, isWarmCozy ? 0.92 : (isFreshLight ? 0.25 : 0.55)),
    );
    final dayScore = normVote(wDay, isFreshLight ? 0.90 : (isWarmCozy ? 0.45 : 0.72));
    final nightScore = normVote(wNight, isWarmCozy ? 0.90 : (isFreshLight ? 0.40 : 0.68));
    final longevity = concentration == 'Extrait de Parfum' || concentration == 'Parfum' || concentration == 'Elixir'
        ? 4.5
        : concentration == 'Cologne' || concentration == 'Body Mist'
            ? 2.5
            : (isWarmCozy ? 4.2 : 3.6);
    final sillage = isWarmCozy ? 4.0 : 3.3;

    final suggestedCats = <String>[];
    if (isWarmCozy) {
      suggestedCats.addAll(['cat_winter', 'cat_evening']);
    }
    if (isFreshLight) {
      suggestedCats.addAll(['cat_summer', 'cat_work', 'cat_daily']);
    }
    if (suggestedCats.isEmpty) {
      suggestedCats.add('cat_daily');
    }

    return ParsedPerfumeDraft(
      name: name,
      brand: brand,
      concentration: concentration,
      topNotes: topNotes,
      heartNotes: heartNotes,
      baseNotes: baseNotes,
      accords: accords,
      seasons: seasons,
      dayScore: dayScore,
      nightScore: nightScore,
      longevity: longevity,
      sillage: sillage,
      suggestedCategoryIds: suggestedCats,
      url: resolvedUrl,
    );
  }

  /// Fetches an open perfume URL and parses its notes & accords.
  /// Returns null if blocked by Cloudflare/anti-bot so the UI can guide to Smart Paste.
  static Future<ParsedPerfumeDraft?> fetchAndParseUrl(String targetUrl) async {
    final uri = Uri.tryParse(targetUrl.trim());
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https'))) {
      throw Exception('Invalid URL');
    }

    final res = await http.get(
      uri,
      headers: {
        'User-Agent': 'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
      },
    ).timeout(const Duration(seconds: 10));

    final lower = res.body.toLowerCase();
    if (res.statusCode == 403 ||
        res.statusCode == 429 ||
        lower.contains('cf-browser-verification') ||
        lower.contains('just a moment...')) {
      return null; // Blocked by Cloudflare
    }

    final titleM = RegExp(r'<title[^>]*>([\s\S]*?)</title>', caseSensitive: false).firstMatch(res.body);
    final descM = RegExp(
      r'''<meta[^>]+(?:name=["']description["']|property=["']og:description["'])[^>]+content=["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(res.body);

    final plain = res.body
        .replaceAll(RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '\n')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\n{2,}'), '\n');

    return parseFromText(
      plain,
      title: titleM?.group(1)?.trim() ?? '',
      description: descM?.group(1)?.trim() ?? '',
      url: targetUrl.trim(),
    );
  }
}
