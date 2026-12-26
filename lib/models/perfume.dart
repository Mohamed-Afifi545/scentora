class AccordItem {
  final String name;
  final double intensity; // 0.1 to 1.0

  const AccordItem({
    required this.name,
    required this.intensity,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'intensity': intensity,
      };

  factory AccordItem.fromJson(Map<String, dynamic> json) => AccordItem(
        name: json['name'] as String? ?? 'Woody',
        intensity: (json['intensity'] as num?)?.toDouble() ?? 0.6,
      );

  AccordItem copyWith({String? name, double? intensity}) => AccordItem(
        name: name ?? this.name,
        intensity: intensity ?? this.intensity,
      );
}

class SeasonSuitability {
  final double spring; // 0.0 to 1.0
  final double summer;
  final double fall;
  final double winter;

  const SeasonSuitability({
    this.spring = 0.5,
    this.summer = 0.5,
    this.fall = 0.5,
    this.winter = 0.5,
  });

  Map<String, dynamic> toJson() => {
        'spring': spring,
        'summer': summer,
        'fall': fall,
        'winter': winter,
      };

  factory SeasonSuitability.fromJson(Map<String, dynamic> json) =>
      SeasonSuitability(
        spring: (json['spring'] as num?)?.toDouble() ?? 0.5,
        summer: (json['summer'] as num?)?.toDouble() ?? 0.5,
        fall: (json['fall'] as num?)?.toDouble() ?? 0.5,
        winter: (json['winter'] as num?)?.toDouble() ?? 0.5,
      );

  SeasonSuitability copyWith({
    double? spring,
    double? summer,
    double? fall,
    double? winter,
  }) =>
      SeasonSuitability(
        spring: spring ?? this.spring,
        summer: summer ?? this.summer,
        fall: fall ?? this.fall,
        winter: winter ?? this.winter,
      );
}

class Perfume {
  final String id;
  final String name;
  final String brand;
  final String concentration; // EDP, EDT, Parfum, Extrait, Elixir, Mist
  final String productType; // Perfume, Body Mist, Body Lotion, Perfume Oil
  final List<String> topNotes;
  final List<String> heartNotes;
  final List<String> baseNotes;
  final List<AccordItem> accords;
  final SeasonSuitability seasons;
  final double dayScore; // 0.0 to 1.0
  final double nightScore; // 0.0 to 1.0
  final double longevity; // 1.0 to 5.0 (1=Weak, 5=Eternal)
  final double sillage; // 1.0 to 5.0 (1=Intimate, 5=Enormous)
  final double fillLevel; // 0.0 to 1.0 (bottle remaining %)
  final bool isWishlist;
  final List<String> categoryIds;
  final String fragranticaUrl;
  final String? imagePath; // local file path from gallery/camera
  final bool isFavorite;
  final bool inMonthlyTray;
  final int complimentsCount;
  final DateTime? macerationStartDate;
  final double? price;
  final String currency;
  final int? bottleSizeMl;
  final bool isArchived;
  final String archiveStatus; // '' | 'finished' | 'decluttered'
  final bool? wouldRepurchase;
  final String notesMemo;
  final bool isSample;
  final DateTime createdAt;

  const Perfume({
    required this.id,
    required this.name,
    required this.brand,
    this.concentration = 'EDP',
    this.productType = 'Perfume',
    this.topNotes = const [],
    this.heartNotes = const [],
    this.baseNotes = const [],
    this.accords = const [],
    this.seasons = const SeasonSuitability(),
    this.dayScore = 0.5,
    this.nightScore = 0.5,
    this.longevity = 3.5,
    this.sillage = 3.0,
    this.fillLevel = 1.0,
    this.isWishlist = false,
    this.categoryIds = const [],
    this.fragranticaUrl = '',
    this.imagePath,
    this.isFavorite = false,
    this.inMonthlyTray = false,
    this.complimentsCount = 0,
    this.macerationStartDate,
    this.price,
    this.currency = 'EGP',
    this.bottleSizeMl,
    this.isArchived = false,
    this.archiveStatus = '',
    this.wouldRepurchase,
    this.notesMemo = '',
    this.isSample = false,
    required this.createdAt,
  });

  int get macerationDays => macerationStartDate == null
      ? 0
      : DateTime.now().difference(macerationStartDate!).inDays.clamp(0, 9999);

  int get macerationWeeks => macerationDays ~/ 7;

  List<String> get allNotes => [...topNotes, ...heartNotes, ...baseNotes];

  String get primaryAccord => accords.isNotEmpty ? accords.first.name : 'Woody';

  /// Estimated "weight" of the perfume (0.0 light/fresh -> 1.0 heavy/resinous)
  /// Used by the layering engine to determine spray/application order.
  /// Body Lotions & Perfume Oils anchor first; Body Mists float on top.
  double get scentWeight {
    if (productType == 'Body Lotion') return 1.0;
    if (productType == 'Perfume Oil') return 0.95;
    double weight = ((longevity / 5.0) * 0.4) + ((sillage / 5.0) * 0.3);
    if (productType == 'Body Mist') weight -= 0.25;
    final lowerAccords = accords.map((a) => a.name.toLowerCase()).toList();
    const heavyAccords = [
      'oud',
      'amber',
      'leather',
      'smoky',
      'balsamic',
      'warm spicy',
      'vanilla',
      'sweet',
      'woody',
      'patchouli',
      'tobacco',
      'animalic',
      'gourmand',
      'caramel',
      'resinous',
    ];
    const lightAccords = [
      'citrus',
      'fresh',
      'aquatic',
      'ozonic',
      'green',
      'fresh spicy',
      'aromatic',
      'marine',
      'soapy',
    ];
    for (int i = 0; i < lowerAccords.length && i < 3; i++) {
      final a = lowerAccords[i];
      final factor = i == 0 ? 0.16 : 0.08;
      if (heavyAccords.any((h) => a.contains(h))) weight += factor;
      if (lightAccords.any((l) => a.contains(l))) weight -= factor;
    }
    return weight.clamp(0.1, 1.0);
  }

  String get resolvedFragranticaUrl {
    if (fragranticaUrl.trim().isNotEmpty) return fragranticaUrl.trim();
    final query = Uri.encodeComponent('$brand $name');
    return 'https://www.fragrantica.com/search/?query=$query';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'brand': brand,
        'concentration': concentration,
        'productType': productType,
        'topNotes': topNotes,
        'heartNotes': heartNotes,
        'baseNotes': baseNotes,
        'accords': accords.map((a) => a.toJson()).toList(),
        'seasons': seasons.toJson(),
        'dayScore': dayScore,
        'nightScore': nightScore,
        'longevity': longevity,
        'sillage': sillage,
        'fillLevel': fillLevel,
        'isWishlist': isWishlist,
        'categoryIds': categoryIds,
        'fragranticaUrl': fragranticaUrl,
        'imagePath': imagePath,
        'isFavorite': isFavorite,
        'inMonthlyTray': inMonthlyTray,
        'complimentsCount': complimentsCount,
        'macerationStartDate': macerationStartDate?.toIso8601String(),
        'price': price,
        'currency': currency,
        'bottleSizeMl': bottleSizeMl,
        'isArchived': isArchived,
        'archiveStatus': archiveStatus,
        'wouldRepurchase': wouldRepurchase,
        'notesMemo': notesMemo,
        'isSample': isSample,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Perfume.fromJson(Map<String, dynamic> json) => Perfume(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        brand: json['brand'] as String? ?? '',
        concentration: json['concentration'] as String? ?? 'EDP',
        productType: json['productType'] as String? ?? 'Perfume',
        topNotes: (json['topNotes'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        heartNotes: (json['heartNotes'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        baseNotes: (json['baseNotes'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        accords: (json['accords'] as List<dynamic>?)
                ?.map((e) => AccordItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        seasons: json['seasons'] != null
            ? SeasonSuitability.fromJson(
                json['seasons'] as Map<String, dynamic>)
            : const SeasonSuitability(),
        dayScore: (json['dayScore'] as num?)?.toDouble() ?? 0.5,
        nightScore: (json['nightScore'] as num?)?.toDouble() ?? 0.5,
        longevity: (json['longevity'] as num?)?.toDouble() ?? 3.5,
        sillage: (json['sillage'] as num?)?.toDouble() ?? 3.0,
        fillLevel: (json['fillLevel'] as num?)?.toDouble().clamp(0.0, 1.0) ?? 1.0,
        isWishlist: json['isWishlist'] as bool? ?? false,
        categoryIds: (json['categoryIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        fragranticaUrl: json['fragranticaUrl'] as String? ?? '',
        imagePath: json['imagePath'] as String?,
        isFavorite: json['isFavorite'] as bool? ?? false,
        inMonthlyTray: json['inMonthlyTray'] as bool? ?? false,
        complimentsCount: (json['complimentsCount'] as num?)?.toInt() ?? 0,
        macerationStartDate: json['macerationStartDate'] != null
            ? DateTime.tryParse(json['macerationStartDate'] as String)
            : null,
        price: (json['price'] as num?)?.toDouble(),
        currency: json['currency'] as String? ?? 'EGP',
        bottleSizeMl: (json['bottleSizeMl'] as num?)?.toInt(),
        isArchived: json['isArchived'] as bool? ?? false,
        archiveStatus: json['archiveStatus'] as String? ?? '',
        wouldRepurchase: json['wouldRepurchase'] as bool?,
        notesMemo: json['notesMemo'] as String? ?? '',
        isSample: json['isSample'] as bool? ?? false,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );

  Perfume copyWith({
    String? id,
    String? name,
    String? brand,
    String? concentration,
    String? productType,
    List<String>? topNotes,
    List<String>? heartNotes,
    List<String>? baseNotes,
    List<AccordItem>? accords,
    SeasonSuitability? seasons,
    double? dayScore,
    double? nightScore,
    double? longevity,
    double? sillage,
    double? fillLevel,
    bool? isWishlist,
    List<String>? categoryIds,
    String? fragranticaUrl,
    String? imagePath,
    bool clearImagePath = false,
    bool? isFavorite,
    bool? inMonthlyTray,
    int? complimentsCount,
    DateTime? macerationStartDate,
    bool clearMaceration = false,
    double? price,
    bool clearPrice = false,
    String? currency,
    int? bottleSizeMl,
    bool clearBottleSize = false,
    bool? isArchived,
    String? archiveStatus,
    bool? wouldRepurchase,
    bool clearWouldRepurchase = false,
    String? notesMemo,
    bool? isSample,
    DateTime? createdAt,
  }) =>
      Perfume(
        id: id ?? this.id,
        name: name ?? this.name,
        brand: brand ?? this.brand,
        concentration: concentration ?? this.concentration,
        productType: productType ?? this.productType,
        topNotes: topNotes ?? this.topNotes,
        heartNotes: heartNotes ?? this.heartNotes,
        baseNotes: baseNotes ?? this.baseNotes,
        accords: accords ?? this.accords,
        seasons: seasons ?? this.seasons,
        dayScore: dayScore ?? this.dayScore,
        nightScore: nightScore ?? this.nightScore,
        longevity: longevity ?? this.longevity,
        sillage: sillage ?? this.sillage,
        fillLevel: fillLevel ?? this.fillLevel,
        isWishlist: isWishlist ?? this.isWishlist,
        categoryIds: categoryIds ?? this.categoryIds,
        fragranticaUrl: fragranticaUrl ?? this.fragranticaUrl,
        imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
        isFavorite: isFavorite ?? this.isFavorite,
        inMonthlyTray: inMonthlyTray ?? this.inMonthlyTray,
        complimentsCount: complimentsCount ?? this.complimentsCount,
        macerationStartDate: clearMaceration
            ? null
            : (macerationStartDate ?? this.macerationStartDate),
        price: clearPrice ? null : (price ?? this.price),
        currency: currency ?? this.currency,
        bottleSizeMl:
            clearBottleSize ? null : (bottleSizeMl ?? this.bottleSizeMl),
        isArchived: isArchived ?? this.isArchived,
        archiveStatus: archiveStatus ?? this.archiveStatus,
        wouldRepurchase: clearWouldRepurchase
            ? null
            : (wouldRepurchase ?? this.wouldRepurchase),
        notesMemo: notesMemo ?? this.notesMemo,
        isSample: isSample ?? this.isSample,
        createdAt: createdAt ?? this.createdAt,
      );
}

class PerfumeCategory {
  final String id;
  final String nameEn;
  final String nameAr;
  final String descriptionEn;
  final String descriptionAr;
  final String iconKey;
  final int colorValue;
  final bool isDefault;

  const PerfumeCategory({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    this.descriptionEn = '',
    this.descriptionAr = '',
    this.iconKey = 'sparkles',
    this.colorValue = 0xFFB8924A,
    this.isDefault = false,
  });

  String label(bool isArabic) =>
      isArabic && nameAr.isNotEmpty ? nameAr : nameEn;

  String description(bool isArabic) =>
      isArabic && descriptionAr.isNotEmpty ? descriptionAr : descriptionEn;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameEn': nameEn,
        'nameAr': nameAr,
        'descriptionEn': descriptionEn,
        'descriptionAr': descriptionAr,
        'iconKey': iconKey,
        'colorValue': colorValue,
        'isDefault': isDefault,
      };

  factory PerfumeCategory.fromJson(Map<String, dynamic> json) =>
      PerfumeCategory(
        id: json['id'] as String,
        nameEn: json['nameEn'] as String? ?? 'Category',
        nameAr: json['nameAr'] as String? ?? '',
        descriptionEn: json['descriptionEn'] as String? ?? '',
        descriptionAr: json['descriptionAr'] as String? ?? '',
        iconKey: json['iconKey'] as String? ?? 'sparkles',
        colorValue: json['colorValue'] as int? ?? 0xFFB8924A,
        isDefault: json['isDefault'] as bool? ?? false,
      );

  PerfumeCategory copyWith({
    String? nameEn,
    String? nameAr,
    String? descriptionEn,
    String? descriptionAr,
    String? iconKey,
    int? colorValue,
  }) =>
      PerfumeCategory(
        id: id,
        nameEn: nameEn ?? this.nameEn,
        nameAr: nameAr ?? this.nameAr,
        descriptionEn: descriptionEn ?? this.descriptionEn,
        descriptionAr: descriptionAr ?? this.descriptionAr,
        iconKey: iconKey ?? this.iconKey,
        colorValue: colorValue ?? this.colorValue,
        isDefault: isDefault,
      );
}

class SavedCombo {
  final String id;
  final String basePerfumeId;
  final String topPerfumeId;
  final double rating; // 1.0 to 5.0
  final String userNote;
  final String occasion;
  final DateTime createdAt;

  const SavedCombo({
    required this.id,
    required this.basePerfumeId,
    required this.topPerfumeId,
    this.rating = 5.0,
    this.userNote = '',
    this.occasion = '',
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'basePerfumeId': basePerfumeId,
        'topPerfumeId': topPerfumeId,
        'rating': rating,
        'userNote': userNote,
        'occasion': occasion,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SavedCombo.fromJson(Map<String, dynamic> json) => SavedCombo(
        id: json['id'] as String,
        basePerfumeId: json['basePerfumeId'] as String,
        topPerfumeId: json['topPerfumeId'] as String,
        rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
        userNote: json['userNote'] as String? ?? '',
        occasion: json['occasion'] as String? ?? '',
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
            : DateTime.now(),
      );

  SavedCombo copyWith({
    double? rating,
    String? userNote,
    String? occasion,
  }) =>
      SavedCombo(
        id: id,
        basePerfumeId: basePerfumeId,
        topPerfumeId: topPerfumeId,
        rating: rating ?? this.rating,
        userNote: userNote ?? this.userNote,
        occasion: occasion ?? this.occasion,
        createdAt: createdAt,
      );
}

class LayeringRecommendation {
  final Perfume firstSpray; // heavier anchor
  final Perfume secondSpray; // lighter veil
  final int compatibilityScore; // 50 - 99
  final List<String> sharedNotes;
  final String harmonyTagEn;
  final String harmonyTagAr;
  final String reasonEn;
  final String reasonAr;
  final String sprayTipEn;
  final String sprayTipAr;
  final String bestOccasionEn;
  final String bestOccasionAr;

  const LayeringRecommendation({
    required this.firstSpray,
    required this.secondSpray,
    required this.compatibilityScore,
    required this.sharedNotes,
    required this.harmonyTagEn,
    required this.harmonyTagAr,
    required this.reasonEn,
    required this.reasonAr,
    required this.sprayTipEn,
    required this.sprayTipAr,
    required this.bestOccasionEn,
    required this.bestOccasionAr,
  });

  String harmonyTag(bool isArabic) => isArabic ? harmonyTagAr : harmonyTagEn;
  String reason(bool isArabic) => isArabic ? reasonAr : reasonEn;
  String sprayTip(bool isArabic) => isArabic ? sprayTipAr : sprayTipEn;
  String bestOccasion(bool isArabic) =>
      isArabic ? bestOccasionAr : bestOccasionEn;
}

class ScentOfTheDayEntry {
  final String id;
  final DateTime date;
  final List<String> perfumeIds;
  final String note;
  final int compliments;

  const ScentOfTheDayEntry({
    required this.id,
    required this.date,
    required this.perfumeIds,
    this.note = '',
    this.compliments = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'perfumeIds': perfumeIds,
        'note': note,
        'compliments': compliments,
      };

  factory ScentOfTheDayEntry.fromJson(Map<String, dynamic> json) =>
      ScentOfTheDayEntry(
        id: json['id'] as String,
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        perfumeIds: (json['perfumeIds'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        note: json['note'] as String? ?? '',
        compliments: (json['compliments'] as num?)?.toInt() ?? 0,
      );
}

class WardrobeGap {
  final String emoji;
  final String titleEn;
  final String titleAr;
  final String descEn;
  final String descAr;
  final String suggestionEn;
  final String suggestionAr;
  final bool isStrength;

  const WardrobeGap({
    required this.emoji,
    required this.titleEn,
    required this.titleAr,
    required this.descEn,
    required this.descAr,
    required this.suggestionEn,
    required this.suggestionAr,
    this.isStrength = false,
  });

  String title(bool isArabic) => isArabic ? titleAr : titleEn;
  String desc(bool isArabic) => isArabic ? descAr : descEn;
  String suggestion(bool isArabic) => isArabic ? suggestionAr : suggestionEn;
}

class SimilarityMatch {
  final Perfume perfume;
  final int similarityPercent;
  final List<String> sharedNotes;
  final List<String> sharedAccords;

  const SimilarityMatch({
    required this.perfume,
    required this.similarityPercent,
    required this.sharedNotes,
    required this.sharedAccords,
  });
}
