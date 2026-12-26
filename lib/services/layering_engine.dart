import '../l10n/scent_translator.dart';
import '../models/perfume.dart';

class LayeringEngine {
  /// Curated perfumery accord harmony pairs with bilingual descriptions
  static const List<_HarmonyRule> _harmonyRules = [
    _HarmonyRule(
      a: 'vanilla',
      b: 'oud',
      bonus: 18,
      tagEn: 'Velvet Oud Gourmand',
      tagAr: 'عود فانيليا مخملي',
      reasonEn: 'Creamy vanilla softens the smoky depth of oud into a rich, opulent trail.',
      reasonAr: 'الفانيليا الكريمية بتنعّم عمق العود وتدّي أثر فخم ودافي جداً.',
    ),
    _HarmonyRule(
      a: 'rose',
      b: 'oud',
      bonus: 20,
      tagEn: 'Royal Rose & Oud',
      tagAr: 'ورد وعود ملكي',
      reasonEn: 'The classic Middle Eastern signature: luminous rose lifted over dark resinous oud.',
      reasonAr: 'الكومبو الشرقي الملكي الكلاسيكي: الورد المشرق فوق عمق العود الفخم.',
    ),
    _HarmonyRule(
      a: 'vanilla',
      b: 'amber',
      bonus: 17,
      tagEn: 'Golden Amber Warmth',
      tagAr: 'دفء العنبر والفانيليا',
      reasonEn: 'Amber resins amplify vanilla sweetness while adding long-lasting golden depth.',
      reasonAr: 'العنبر بيقوي ثبات الفانيليا ويدّيها عمق دهبي دافي وثابت.',
    ),
    _HarmonyRule(
      a: 'vanilla',
      b: 'woody',
      bonus: 16,
      tagEn: 'Creamy Woods',
      tagAr: 'أخشاب كريمية',
      reasonEn: 'Dry cedar and sandalwood balance sweet vanilla for a smooth, sophisticated dry-down.',
      reasonAr: 'الأخشاب الجافة بتوازن حلاوة الفانيليا وتدّي نهاية ناعمة وشيك.',
    ),
    _HarmonyRule(
      a: 'citrus',
      b: 'woody',
      bonus: 17,
      tagEn: 'Crisp Citrus Woods',
      tagAr: 'انتعاش الحمضيات والأخشاب',
      reasonEn: 'Bright citrus sparks lift grounding woody notes, adding freshness and structure.',
      reasonAr: 'الحمضيات المنعشة بتفتّح الأخشاب وتدّي توازن فخم بين الانتعاش والثبات.',
    ),
    _HarmonyRule(
      a: 'floral',
      b: 'musk',
      bonus: 17,
      tagEn: 'Second-Skin Floral',
      tagAr: 'زهور ومسك ناعم',
      reasonEn: 'Clean white musk wraps floral petals in a soft, airy, skin-like aura.',
      reasonAr: 'المسك النضيف بيلف الزهور في هالة ناعمة وثابتة جداً.',
    ),
    _HarmonyRule(
      a: 'rose',
      b: 'vanilla',
      bonus: 16,
      tagEn: 'Candied Rose Velvet',
      tagAr: 'ورد وفانيليا ناعمة',
      reasonEn: 'Sweet vanilla rounds out fresh rose petals into a romantic, addictive signature.',
      reasonAr: 'الفانيليا بتحوّل الورد لريحة رومانسية دافية وجذابة جداً.',
    ),
    _HarmonyRule(
      a: 'fruity',
      b: 'vanilla',
      bonus: 15,
      tagEn: 'Juicy Gourmand',
      tagAr: 'فاكهة وفانيليا دافية',
      reasonEn: 'Sparkling fruit top notes brighten creamy vanilla so it stays playful yet cozy.',
      reasonAr: 'الفواكه المنعشة بتخلي الفانيليا حيوية ومش تقيلة بزيادة.',
    ),
    _HarmonyRule(
      a: 'warm spicy',
      b: 'vanilla',
      bonus: 18,
      tagEn: 'Spiced Amber Elixir',
      tagAr: 'توابل دافية وفانيليا',
      reasonEn: 'Warm spices like cinnamon and saffron ignite vanilla for an unforgettable evening aura.',
      reasonAr: 'التوابل الدافية زي القرفة والزعفران بتبرز الفانيليا وتدّي فوحان سهرة رهيب.',
    ),
    _HarmonyRule(
      a: 'white floral',
      b: 'amber',
      bonus: 16,
      tagEn: 'Luminous Amber Floral',
      tagAr: 'زهور بيضاء وعنبر',
      reasonEn: 'Radiant jasmine and orange blossom glow beautifully over warm amber undertones.',
      reasonAr: 'الياسمين وزهر البرتقال بيلمعوا فوق قاعدة العنبر الدافية بشكل راقي جداً.',
    ),
    _HarmonyRule(
      a: 'aromatic',
      b: 'citrus',
      bonus: 15,
      tagEn: 'Breezy Aromatic Fresh',
      tagAr: 'انتعاش أروماتيك وحمضيات',
      reasonEn: 'Crisp herbs and citrus create a clean, effortless daytime signature.',
      reasonAr: 'الأعشاب العطرية مع الحمضيات بتعمل ريحة صباحية نضيفة ومنعشة جداً.',
    ),
    _HarmonyRule(
      a: 'coffee',
      b: 'vanilla',
      bonus: 18,
      tagEn: 'Velvet Espresso Gourmand',
      tagAr: 'قهوة وفانيليا مخملية',
      reasonEn: 'Roasted coffee notes melt into creamy vanilla for a rich café-gourmand combo.',
      reasonAr: 'القهوة المحمصة بتندمج مع الفانيليا وتعمل كومبو شتوي دافي وجذاب.',
    ),
    _HarmonyRule(
      a: 'aquatic',
      b: 'citrus',
      bonus: 16,
      tagEn: 'Coastal Breeze',
      tagAr: 'نسيم بحري منعش',
      reasonEn: 'Marine saltiness and zesty citrus boost each other for peak summer refreshment.',
      reasonAr: 'النوتات البحرية مع الحمضيات بيزودوا الانتعاش لأعلى درجة في الصيف.',
    ),
    _HarmonyRule(
      a: 'woody',
      b: 'amber',
      bonus: 15,
      tagEn: 'Resinous Woods',
      tagAr: 'أخشاب وعنبر فخم',
      reasonEn: 'Warm amber and structured woods build a deeply luxurious, long-lasting trail.',
      reasonAr: 'العنبر مع الأخشاب بيعملوا قاعدة فخمة جداً وثابتة لساعات طويلة.',
    ),
    _HarmonyRule(
      a: 'rose',
      b: 'woody',
      bonus: 15,
      tagEn: 'Modern Woody Rose',
      tagAr: 'ورد وأخشاب عصرية',
      reasonEn: 'Crisp cedar and cashmeran modernize classic rose for chic day-to-night wear.',
      reasonAr: 'الأخشاب بتدّي الورد لمسة عصرية شيك تنفع للنهار والليل.',
    ),
  ];

  /// Returns ranked layering recommendations for a specific [target] perfume
  /// using only the other perfumes in [wardrobe].
  static List<LayeringRecommendation> recommendFor(
    Perfume target,
    List<Perfume> wardrobe, {
    int limit = 6,
  }) {
    final candidates = wardrobe.where((p) => p.id != target.id).toList();
    if (candidates.isEmpty) return [];

    final recs = candidates.map((other) => evaluatePair(target, other)).toList()
      ..sort((a, b) => b.compatibilityScore.compareTo(a.compatibilityScore));

    return recs.take(limit).toList();
  }

  /// Discovers the highest-scoring unique pairs across the entire [wardrobe].
  static List<LayeringRecommendation> discoverTopPairs(
    List<Perfume> wardrobe, {
    int limit = 12,
  }) {
    if (wardrobe.length < 2) return [];
    final pairs = <LayeringRecommendation>[];
    for (int i = 0; i < wardrobe.length; i++) {
      for (int j = i + 1; j < wardrobe.length; j++) {
        pairs.add(evaluatePair(wardrobe[i], wardrobe[j]));
      }
    }
    pairs.sort((a, b) => b.compatibilityScore.compareTo(a.compatibilityScore));
    return pairs.take(limit).toList();
  }

  /// Evaluates any 2 perfumes and produces score, spray order, and explanation.
  static LayeringRecommendation evaluatePair(Perfume p1, Perfume p2) {
    // Determine spray order: heavier / longer-lasting perfume goes FIRST as base anchor
    final bool p1IsHeavier = p1.scentWeight >= p2.scentWeight;
    final Perfume firstSpray = p1IsHeavier ? p1 : p2;
    final Perfume secondSpray = p1IsHeavier ? p2 : p1;

    double score = 58.0;

    // 1. Shared Bridge Notes
    final notes1 = p1.allNotes.map((n) => n.toLowerCase().trim()).toSet();
    final sharedNotes = <String>[];
    for (final note in p2.allNotes) {
      final lower = note.toLowerCase().trim();
      if (notes1.contains(lower) ||
          notes1.any((n1) =>
              (n1.length > 3 && lower.contains(n1)) ||
              (lower.length > 3 && n1.contains(lower)))) {
        if (!sharedNotes.any((s) => s.toLowerCase() == lower)) {
          sharedNotes.add(note);
        }
      }
    }
    score += (sharedNotes.length * 6.5).clamp(0, 20);

    // 2. Accord Harmony Rules
    final accords1 = p1.accords.take(4).map((a) => a.name.toLowerCase()).toList();
    final accords2 = p2.accords.take(4).map((a) => a.name.toLowerCase()).toList();

    _HarmonyRule? bestRule;
    for (final rule in _harmonyRules) {
      final forward = accords1.any((a) => a.contains(rule.a)) &&
          accords2.any((b) => b.contains(rule.b));
      final reverse = accords1.any((a) => a.contains(rule.b)) &&
          accords2.any((b) => b.contains(rule.a));
      if (forward || reverse) {
        if (bestRule == null || rule.bonus > bestRule.bonus) {
          bestRule = rule;
        }
      }
    }
    if (bestRule != null) {
      score += bestRule.bonus;
    }

    // 3. Structural Contrast Bonus (heavy base + lighter veil layers best)
    final weightDiff = (firstSpray.scentWeight - secondSpray.scentWeight).abs();
    if (weightDiff >= 0.15 && weightDiff <= 0.55) {
      score += 8.0;
    }

    // 4. Mild Clash Penalty (e.g. Aquatic + heavy Oud/Tobacco)
    final hasAquatic = accords1.any((a) => a.contains('aquatic') || a.contains('marine')) ||
        accords2.any((a) => a.contains('aquatic') || a.contains('marine'));
    final hasHeavyOud = accords1.any((a) => a.contains('oud') || a.contains('tobacco')) ||
        accords2.any((a) => a.contains('oud') || a.contains('tobacco'));
    if (hasAquatic && hasHeavyOud) {
      score -= 16.0;
    }

    final finalScore = score.round().clamp(52, 99);

    // Build reason strings
    final String harmonyTagEn = bestRule?.tagEn ??
        (sharedNotes.isNotEmpty ? 'Shared-Note Bridge' : 'Balanced Contrast');
    final String harmonyTagAr = bestRule?.tagAr ??
        (sharedNotes.isNotEmpty ? 'ترابط بنوتات مشتركة' : 'توازن متناغم');

    final String bridgeEn = sharedNotes.isNotEmpty
        ? ' Shared bridge notes (${sharedNotes.take(3).join(", ")}) blend them seamlessly.'
        : '';
    final String bridgeAr = sharedNotes.isNotEmpty
        ? ' وجود نوتات مشتركة (${sharedNotes.take(3).map((n) => ScentTranslator.note(n, true)).join("، ")}) بيخليهم يندمجوا بنعومة.'
        : '';

    final String reasonEn = (bestRule?.reasonEn ??
            '${firstSpray.primaryAccord} depth anchors ${secondSpray.primaryAccord} brightness for a bespoke layered trail.') +
        bridgeEn;

    final String reasonAr = (bestRule?.reasonAr ??
            'عمق ${ScentTranslator.accord(firstSpray.primaryAccord, true)} بيثبّت إشراقة ${ScentTranslator.accord(secondSpray.primaryAccord, true)} ويدّي ريحة مميزة ومختلفة.') +
        bridgeAr;

    final String firstActionEn = firstSpray.productType == 'Body Lotion'
        ? 'Smooth ${firstSpray.name} lotion onto skin first'
        : firstSpray.productType == 'Perfume Oil'
            ? 'Dab ${firstSpray.name} oil on pulse points first'
            : 'Apply 2 sprays of ${firstSpray.name} first on pulse points';
    final String secondActionEn = secondSpray.productType == 'Body Mist'
        ? 'finish with a generous veil of ${secondSpray.name} mist.'
        : 'mist 1–2 sprays of ${secondSpray.name} over it.';

    final String firstActionAr = firstSpray.productType == 'Body Lotion'
        ? 'ادهني لوشن ${firstSpray.name} على البشرة الأول'
        : firstSpray.productType == 'Perfume Oil'
            ? 'حطي نقط من زيت ${firstSpray.name} على أماكن النبض الأول'
            : 'رشّي رشتين من ${firstSpray.name} الأول على أماكن النبض';
    final String secondActionAr = secondSpray.productType == 'Body Mist'
        ? 'واختمي برشّة منعشة من ميست ${secondSpray.name} فوقه.'
        : 'وبعدها رشّة أو اتنين من ${secondSpray.name} فوقه.';

    final String sprayTipEn = '$firstActionEn, wait 30 seconds, then $secondActionEn';
    final String sprayTipAr = '$firstActionAr، استني 30 ثانية، $secondActionAr';

    // Best occasion estimation
    final avgNight = (firstSpray.nightScore + secondSpray.nightScore) / 2;
    final avgDay = (firstSpray.dayScore + secondSpray.dayScore) / 2;
    final avgWinter = (firstSpray.seasons.winter + secondSpray.seasons.winter) / 2;
    final avgSummer = (firstSpray.seasons.summer + secondSpray.seasons.summer) / 2;

    String occEn;
    String occAr;
    if (avgNight > avgDay + 0.18) {
      occEn = avgWinter > 0.65 ? 'Evening & Winter Nights' : 'Evening & Date Night';
      occAr = avgWinter > 0.65 ? 'سهرات وليالي الشتاء' : 'سهرة وخروجة مسائية';
    } else if (avgDay > avgNight + 0.18) {
      occEn = avgSummer > 0.65 ? 'Work & Sunny Daytime' : 'Office & Everyday Chic';
      occAr = avgSummer > 0.65 ? 'الشغل والنهار الصيفي' : 'الشغل والاستخدام اليومي';
    } else {
      occEn = 'Versatile Day-to-Night';
      occAr = 'متنوع للنهار والليل';
    }

    return LayeringRecommendation(
      firstSpray: firstSpray,
      secondSpray: secondSpray,
      compatibilityScore: finalScore,
      sharedNotes: sharedNotes,
      harmonyTagEn: harmonyTagEn,
      harmonyTagAr: harmonyTagAr,
      reasonEn: reasonEn,
      reasonAr: reasonAr,
      sprayTipEn: sprayTipEn,
      sprayTipAr: sprayTipAr,
      bestOccasionEn: occEn,
      bestOccasionAr: occAr,
    );
  }

  /// Checks how similar a Wishlist perfume is to perfumes already owned in [ownedWardrobe].
  static List<SimilarityMatch> findSimilarOwned(
    Perfume candidate,
    List<Perfume> ownedWardrobe, {
    int limit = 3,
  }) {
    final candNotes = candidate.allNotes.map((n) => n.toLowerCase().trim()).toSet();
    final candAccords = candidate.accords.map((a) => a.name.toLowerCase().trim()).toSet();

    final matches = <SimilarityMatch>[];
    for (final owned in ownedWardrobe) {
      if (owned.id == candidate.id) continue;
      final ownedNotes = owned.allNotes.map((n) => n.toLowerCase().trim()).toSet();
      final ownedAccords = owned.accords.map((a) => a.name.toLowerCase().trim()).toSet();

      final sharedNotes = <String>[];
      for (final n in owned.allNotes) {
        final l = n.toLowerCase().trim();
        if (candNotes.contains(l)) sharedNotes.add(n);
      }

      final sharedAccords = <String>[];
      for (final a in owned.accords) {
        final l = a.name.toLowerCase().trim();
        if (candAccords.contains(l)) sharedAccords.add(a.name);
      }

      final unionNotes = {...candNotes, ...ownedNotes}.length;
      final unionAccords = {...candAccords, ...ownedAccords}.length;
      final noteRatio = unionNotes == 0 ? 0.0 : sharedNotes.length / unionNotes;
      final accordRatio = unionAccords == 0 ? 0.0 : sharedAccords.length / unionAccords;

      final sim = ((accordRatio * 0.6 + noteRatio * 0.4) * 100).round().clamp(0, 99);
      if (sim >= 25) {
        matches.add(SimilarityMatch(
          perfume: owned,
          similarityPercent: sim,
          sharedNotes: sharedNotes,
          sharedAccords: sharedAccords,
        ));
      }
    }

    matches.sort((a, b) => b.similarityPercent.compareTo(a.similarityPercent));
    return matches.take(limit).toList();
  }
}

class _HarmonyRule {
  final String a;
  final String b;
  final double bonus;
  final String tagEn;
  final String tagAr;
  final String reasonEn;
  final String reasonAr;

  const _HarmonyRule({
    required this.a,
    required this.b,
    required this.bonus,
    required this.tagEn,
    required this.tagAr,
    required this.reasonEn,
    required this.reasonAr,
  });
}
