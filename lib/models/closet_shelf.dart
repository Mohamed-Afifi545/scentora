import 'perfume.dart';

/// Freeform 2D placement of a single perfume bottle on a [ClosetShelf].
/// Coordinates [x] (left -> right) and [y] (back -> front) are normalized 0.0..1.0.
class ClosetPlacement {
  final String perfumeId;
  final double x;
  final double y;

  const ClosetPlacement({
    required this.perfumeId,
    required this.x,
    required this.y,
  });

  ClosetPlacement copyWith({
    String? perfumeId,
    double? x,
    double? y,
  }) {
    return ClosetPlacement(
      perfumeId: perfumeId ?? this.perfumeId,
      x: (x ?? this.x).clamp(0.04, 0.96),
      y: (y ?? this.y).clamp(0.08, 0.89),
    );
  }

  Map<String, dynamic> toJson() => {
        'perfumeId': perfumeId,
        'x': x,
        'y': y,
      };

  factory ClosetPlacement.fromJson(Map<String, dynamic> json) {
    return ClosetPlacement(
      perfumeId: (json['perfumeId'] ?? '').toString(),
      x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(0.04, 0.96),
      y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(0.08, 0.89),
    );
  }
}

/// A real physical shelf, cabinet tier, drawer, or vanity tray holding an unlimited
/// number of freely positioned perfume bottles (even 40+ bottles on one shelf!).
class ClosetShelf {
  final String id;
  final String name;
  final String? photoPath; // Optional real shelf photo (local path or web data URI)
  final double iconScale; // Bottle icon size multiplier (0.55 .. 1.45)
  final List<ClosetPlacement> placements;

  const ClosetShelf({
    required this.id,
    required this.name,
    this.photoPath,
    this.iconScale = 1.0,
    this.placements = const [],
  });

  ClosetShelf copyWith({
    String? id,
    String? name,
    String? photoPath,
    bool clearPhoto = false,
    double? iconScale,
    List<ClosetPlacement>? placements,
  }) {
    return ClosetShelf(
      id: id ?? this.id,
      name: name ?? this.name,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      iconScale: (iconScale ?? this.iconScale).clamp(0.55, 1.45),
      placements: placements ?? this.placements,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'photoPath': photoPath,
        'iconScale': iconScale,
        'placements': placements.map((p) => p.toJson()).toList(),
      };

  factory ClosetShelf.fromJson(Map<String, dynamic> json) {
    return ClosetShelf(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Shelf').toString(),
      photoPath: json['photoPath'] as String?,
      iconScale: ((json['iconScale'] as num?)?.toDouble() ?? 1.0)
          .clamp(0.55, 1.45),
      placements: (json['placements'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ClosetPlacement.fromJson)
          .where((p) => p.perfumeId.isNotEmpty)
          .toList(),
    );
  }
}

/// Computed 2D spatial GPS + closest real-world neighbor landmarks for a placed bottle.
class ClosetLocationInfo {
  final ClosetShelf shelf;
  final int shelfIndex;
  final ClosetPlacement placement;
  final Perfume perfume;
  final Perfume? frontNeighbor;
  final Perfume? leftNeighbor;
  final Perfume? rightNeighbor;

  const ClosetLocationInfo({
    required this.shelf,
    required this.shelfIndex,
    required this.placement,
    required this.perfume,
    this.frontNeighbor,
    this.leftNeighbor,
    this.rightNeighbor,
  });

  String depthZone(bool isArabic) {
    if (placement.y < 0.34) {
      return isArabic ? 'في عمق الرف (ورا)' : 'Deep Back';
    }
    if (placement.y < 0.67) {
      return isArabic ? 'في نص الرف' : 'Middle Depth';
    }
    return isArabic ? 'قدام إيدك (الأمام)' : 'Front Edge';
  }

  String horizZone(bool isArabic) {
    if (placement.x < 0.34) {
      return isArabic ? 'ناحية الشمال' : 'Left Side';
    }
    if (placement.x > 0.66) {
      return isArabic ? 'ناحية اليمين' : 'Right Side';
    }
    return isArabic ? 'في الوسط' : 'Center';
  }
}
