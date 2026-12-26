import '../l10n/scent_translator.dart';
import '../models/perfume.dart';

class ScentPersonality {
  final String emoji;
  final String titleEn;
  final String titleAr;
  final String taglineEn;
  final String taglineAr;
  final String descEn;
  final String descAr;
  final String topAccordRaw;
  final String topNoteRaw;
  final String favoriteBrand;
  final double avgLongevity;
  final int accentHex;

  const ScentPersonality({
    required this.emoji,
    required this.titleEn,
    required this.titleAr,
    required this.taglineEn,
    required this.taglineAr,
    required this.descEn,
    required this.descAr,
    required this.topAccordRaw,
    required this.topNoteRaw,
    required this.favoriteBrand,
    required this.avgLongevity,
    required this.accentHex,
  });

  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String tagline(bool isArabic) => isArabic ? taglineAr : taglineEn;
  String desc(bool isArabic) => isArabic ? descAr : descEn;
  String topAccord(bool isArabic) =>
      ScentTranslator.accord(topAccordRaw, isArabic);
  String topNote(bool isArabic) => ScentTranslator.note(topNoteRaw, isArabic);
}

class PersonalityEngine {
  static ScentPersonality? analyze(List<Perfume> owned) {
    if (owned.isEmpty) return null;

    final accordScores = <String, double>{};
    final noteCounts = <String, int>{};
    final brandCounts = <String, int>{};
    double totalLong = 0;
    double totalNight = 0;
    double totalDay = 0;

    for (final p in owned) {
      totalLong += p.longevity;
      totalNight += p.nightScore;
      totalDay += p.dayScore;
      if (p.brand.trim().isNotEmpty) {
        brandCounts[p.brand.trim()] = (brandCounts[p.brand.trim()] ?? 0) + 1;
      }
      for (int i = 0; i < p.accords.length && i < 4; i++) {
        final a = p.accords[i];
        final w = (4 - i) * a.intensity;
        accordScores[a.name] = (accordScores[a.name] ?? 0) + w;
      }
      for (final n in p.allNotes) {
        final t = n.trim();
        if (t.isNotEmpty) noteCounts[t] = (noteCounts[t] ?? 0) + 1;
      }
    }

    final topAccord = accordScores.isEmpty
        ? 'Amber'
        : (accordScores.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .first
            .key;
    final topNote = noteCounts.isEmpty
        ? 'Vanilla'
        : (noteCounts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .first
            .key;
    final favBrand = brandCounts.isEmpty
        ? 'Scentora'
        : (brandCounts.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value)))
            .first
            .key;

    final avgLong = totalLong / owned.length;
    final leansNight = totalNight > totalDay + 0.1 * owned.length;
    final low = topAccord.toLowerCase();

    if (low.contains('vanilla') ||
        low.contains('sweet') ||
        low.contains('gourmand') ||
        low.contains('caramel') ||
        low.contains('coffee')) {
      return ScentPersonality(
        emoji: '🍮',
        titleEn: 'Warm Gourmand Sovereign',
        titleAr: 'ملكة الفانيليا والغورماند الدافي',
        taglineEn: 'Cozy · Irresistible · Velvet Trail',
        taglineAr: 'دفء مخملي · جاذبية لا تقاوم · أثر ثابت',
        descEn:
            'You gravitate toward creamy vanilla, golden sweetness, and enveloping comfort that turns heads and earns nonstop compliments.',
        descAr:
            'ذوقك بيميل للفانيليا الكريمية والحلاوة الدافية الفخمة اللي بتسيب أثر مخملي يخطف الأنظار ويجيبلك إطراءات في كل مكان.',
        topAccordRaw: topAccord,
        topNoteRaw: topNote,
        favoriteBrand: favBrand,
        avgLongevity: avgLong,
        accentHex: 0xFFC88B3A,
      );
    }

    if (low.contains('oud') ||
        low.contains('leather') ||
        low.contains('smoky') ||
        low.contains('warm spicy') ||
        low.contains('amber')) {
      return ScentPersonality(
        emoji: '👑',
        titleEn: 'Royal Oriental Connoisseur',
        titleAr: 'عاشقة الفخامة الشرقية والعود الملكي',
        taglineEn: 'Opulent · Bold · Unforgettable Presence',
        taglineAr: 'فخامة ملكية · حضور طاغي · ثبات استثنائي',
        descEn:
            'Rich amber, regal spices, leather, and oud define your taste — you love high-impact fragrances with unmistakable luxury presence.',
        descAr:
            'العنبر والتوابل الدافية والعود والجلد هما عنوان شياكتك — بتحبي العطور التقيلة الفخمة اللي بتثبت حضورها من أول لحظة.',
        topAccordRaw: topAccord,
        topNoteRaw: topNote,
        favoriteBrand: favBrand,
        avgLongevity: avgLong,
        accentHex: 0xFF9E4B3B,
      );
    }

    if (low.contains('rose') ||
        low.contains('floral') ||
        low.contains('white floral')) {
      return ScentPersonality(
        emoji: '🌹',
        titleEn: 'Velvet Floral Muse',
        titleAr: 'أميرة الزهور والورد المخملي',
        taglineEn: 'Romantic · Luminous · Timelessly Chic',
        taglineAr: 'رومانسية · مشرقة · أناقة خالدة',
        descEn:
            'Blooming roses, luminous white petals, and modern florals are your signature — polished, graceful, and effortlessly captivating.',
        descAr:
            'الورد والزهور البيضاء المشرقة هما بصمتك العطرية — ذوقك أنثوي راقي، ناعم، وبيجمع بين الشياكة الكلاسيكية والعصرية.',
        topAccordRaw: topAccord,
        topNoteRaw: topNote,
        favoriteBrand: favBrand,
        avgLongevity: avgLong,
        accentHex: 0xFFC95A74,
      );
    }

    if (low.contains('citrus') ||
        low.contains('fresh') ||
        low.contains('aquatic') ||
        low.contains('green') ||
        low.contains('fruity')) {
      return ScentPersonality(
        emoji: '☀️',
        titleEn: 'Sunlit Freshness Aura',
        titleAr: 'روح الانتعاش والصيف المشرق',
        taglineEn: 'Radiant · Crisp · Effortlessly Uplifting',
        taglineAr: 'انتعاش حيوي · إشراقة نهارية · خفة راقية',
        descEn:
            'Sparkling fruits, crisp citruses, and breezy aquatic accords light up your shelf — your vibe is vibrant, clean, and magnetic.',
        descAr:
            'الحمضيات المنعشة والفواكه المشرقة والنسيم المائي هما سرك — حضورك كله حيوية ونظافة وجاذبية مبهجة.',
        topAccordRaw: topAccord,
        topNoteRaw: topNote,
        favoriteBrand: favBrand,
        avgLongevity: avgLong,
        accentHex: 0xFF4F9CB8,
      );
    }

    if (low.contains('musk') || low.contains('powdery')) {
      return ScentPersonality(
        emoji: '☁️',
        titleEn: 'Second-Skin Elegance',
        titleAr: 'سحر المسك والنعومة الباودرية',
        taglineEn: 'Clean · Intimate · Quiet Luxury',
        taglineAr: 'فخامة هادية · نعومة قطنية · شياكة نضيفة',
        descEn:
            'Soft white musk and velvety powdery notes embody quiet luxury — effortless, intimate, and impossibly chic.',
        descAr:
            'المسك الأبيض والنوتات الباودرية الناعمة هما تعريف الفخامة الهادية — ريحة نضيفة وقريبة للقلب وشيك في كل وقت.',
        topAccordRaw: topAccord,
        topNoteRaw: topNote,
        favoriteBrand: favBrand,
        avgLongevity: avgLong,
        accentHex: 0xFF8C7AA8,
      );
    }

    return ScentPersonality(
      emoji: leansNight ? '🌙' : '🪵',
      titleEn: leansNight ? 'Midnight Niche Collector' : 'Modern Woody Aesthete',
      titleAr: leansNight ? 'جامعة عطور السهرات والنيش' : 'أناقة الأخشاب العصرية',
      taglineEn: 'Refined · Curated · Signature Taste',
      taglineAr: 'ذوق رفيع · اختيارات مميزة · بصمة خاصة',
      descEn:
          'You curate balanced, structured woods and distinctive signatures that stand out from the crowd with effortless sophistication.',
      descAr:
          'مجموعتك متوازنة وذوقك ناضج وراقي — بتختاري عطور مميزة ومش تقليدية تسيب انطباع فخم وخاص بيكي.',
      topAccordRaw: topAccord,
      topNoteRaw: topNote,
      favoriteBrand: favBrand,
      avgLongevity: avgLong,
      accentHex: 0xFFB8924A,
    );
  }
}
