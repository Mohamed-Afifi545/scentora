import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../widgets/platform_image_stub.dart'
    if (dart.library.io) '../widgets/platform_image_io.dart' as platform_img;

class CloudUserProfile {
  final String displayName;
  final String email;
  final String? photoUrl;

  const CloudUserProfile({
    required this.displayName,
    required this.email,
    this.photoUrl,
  });
}

class CloudBackupSummary {
  final String fileId;
  final DateTime? modifiedTime;
  final int perfumeCount;
  final int shelfCount;
  final int photoCount;
  final Map<String, dynamic> payload;

  const CloudBackupSummary({
    required this.fileId,
    required this.perfumeCount,
    required this.shelfCount,
    required this.photoCount,
    required this.payload,
    this.modifiedTime,
  });
}

class CloudSyncStats {
  final int perfumeCount;
  final int photosUploaded;
  final int photosReused;
  final DateTime syncedAt;

  const CloudSyncStats({
    required this.perfumeCount,
    required this.photosUploaded,
    required this.photosReused,
    required this.syncedAt,
  });
}

class _DriveFileMeta {
  final String id;
  final String name;
  final DateTime? modifiedTime;

  const _DriveFileMeta({
    required this.id,
    required this.name,
    this.modifiedTime,
  });
}

/// Zero-bloat Google Sign-In + Google Drive `appDataFolder` Cloud Sync service.
///
/// - Uses ONLY the non-sensitive `drive.appdata` scope (private hidden folder
///   belonging strictly to Scentora — cannot access user's personal Drive files).
/// - Stores wardrobe JSON (`scentora_wardrobe_v1.json`) plus every personal
///   camera/gallery bottle photo and real closet shelf photo incrementally as
///   content-fingerprinted JPEG assets (skipping unchanged photos on re-sync
///   and pruning old replaced photos automatically).
class GoogleDriveSyncService {
  static const String driveAppDataScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const String backupFileName = 'scentora_wardrobe_v1.json';
  static const String _photoPrefix = 'scentora_photo_';

  /// Optional built-in Web OAuth Client ID (Android does NOT need this — it
  /// authenticates natively using Package Name + Release Keystore SHA-1).
  static const String defaultWebClientId = '';

  GoogleSignIn? _client;
  String _activeWebClientId = defaultWebClientId;

  GoogleSignIn _ensureClient({String? webClientId}) {
    final desired = (webClientId != null && webClientId.trim().isNotEmpty)
        ? webClientId.trim()
        : defaultWebClientId;
    if (_client != null && _activeWebClientId == desired) {
      return _client!;
    }
    _activeWebClientId = desired;
    _client = GoogleSignIn(
      clientId: (kIsWeb && desired.isNotEmpty) ? desired : null,
      scopes: const ['email', 'profile', driveAppDataScope],
    );
    return _client!;
  }

  /// True for local Android camera/gallery file paths or Web base64 data URIs
  /// (false for public Fragrantica/web URLs which stay lightweight in JSON).
  static bool isLocalPersonalPhoto(String? path) {
    if (path == null) return false;
    final p = path.trim();
    if (p.isEmpty) return false;
    if (p.startsWith('http://') || p.startsWith('https://')) return false;
    if (p.startsWith('cloud_photo:')) return false;
    return true;
  }

  /// Deterministic compact 32-bit FNV-1a + length fingerprint for incremental photo sync.
  static String computePhotoFingerprint(Uint8List bytes) {
    int hash = 0x811c9dc5;
    final step = bytes.length > 4096 ? (bytes.length ~/ 2048) : 1;
    for (int i = 0; i < bytes.length; i += step) {
      hash ^= bytes[i];
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return '${hash.toRadixString(16).padLeft(8, '0')}_${bytes.length}';
  }

  /// Builds an RFC 2046 `multipart/related` body for Google Drive v3 upload.
  static Uint8List buildMultipartRelatedBody({
    required String boundary,
    required Map<String, dynamic> metadata,
    required String contentType,
    required Uint8List contentBytes,
  }) {
    final builder = BytesBuilder(copy: false);
    final header1 = '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n'
        '${jsonEncode(metadata)}\r\n'
        '--$boundary\r\n'
        'Content-Type: $contentType\r\n\r\n';
    builder.add(utf8.encode(header1));
    builder.add(contentBytes);
    builder.add(utf8.encode('\r\n--$boundary--'));
    return builder.takeBytes();
  }

  static Future<Uint8List?> readLocalPhotoBytes(String path) async {
    final trimmed = path.trim();
    if (trimmed.startsWith('data:')) {
      final commaIdx = trimmed.indexOf(',');
      if (commaIdx == -1) return null;
      try {
        return base64Decode(trimmed.substring(commaIdx + 1));
      } catch (_) {
        return null;
      }
    }
    return platform_img.readLocalFileBytes(trimmed);
  }

  static Future<String?> persistRestoredPhotoBytes(
    Uint8List bytes,
    String fileName,
  ) async {
    if (kIsWeb) {
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
    return platform_img.saveBytesToLocalFile(bytes, fileName);
  }

  static String _sanitizeId(String raw) =>
      raw.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');

  static CloudUserProfile _toProfile(GoogleSignInAccount acc) {
    return CloudUserProfile(
      displayName: (acc.displayName ?? '').trim().isNotEmpty
          ? acc.displayName!.trim()
          : acc.email.split('@').first,
      email: acc.email,
      photoUrl: acc.photoUrl,
    );
  }

  /// Attempts silent sign-in on app startup so returning users stay signed in.
  Future<CloudUserProfile?> trySilentSignIn({String? webClientId}) async {
    if (kIsWeb &&
        (webClientId == null || webClientId.trim().isEmpty) &&
        defaultWebClientId.isEmpty) {
      return null;
    }
    try {
      final client = _ensureClient(webClientId: webClientId);
      final acc = await client.signInSilently();
      return acc == null ? null : _toProfile(acc);
    } catch (_) {
      return null;
    }
  }

  /// Launches the interactive Google Sign-In flow requesting `drive.appdata`.
  Future<CloudUserProfile?> signIn({String? webClientId}) async {
    if (kIsWeb &&
        (webClientId == null || webClientId.trim().isEmpty) &&
        defaultWebClientId.isEmpty) {
      throw Exception(
        'WEB_CLIENT_ID_MISSING',
      );
    }
    final client = _ensureClient(webClientId: webClientId);
    final acc = await client.signIn();
    if (acc == null) return null;
    if (kIsWeb) {
      // Ensure drive.appdata scope is granted on Web GIS flow
      await client.requestScopes(const [driveAppDataScope]);
    }
    return _toProfile(acc);
  }

  Future<void> signOut() async {
    try {
      await _client?.signOut();
    } catch (_) {}
  }

  Future<Map<String, String>> _getAuthHeaders({String? webClientId}) async {
    final client = _ensureClient(webClientId: webClientId);
    var acc = client.currentUser;
    acc ??= await client.signInSilently();
    if (acc == null) {
      throw Exception('Not signed in to Google');
    }
    final headers = await acc.authHeaders;
    if (!headers.containsKey('Authorization')) {
      throw Exception('Missing Google Drive authorization token');
    }
    return headers;
  }

  Future<List<_DriveFileMeta>> _listAppDataFiles(
    Map<String, String> authHeaders,
  ) async {
    final uri = Uri.parse(
      'https://www.googleapis.com/drive/v3/files'
      '?spaces=appDataFolder&pageSize=1000&fields=files(id,name,modifiedTime)',
    );
    final res = await http
        .get(uri, headers: authHeaders)
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('Google Drive list failed (HTTP ${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final files = (data['files'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    return files
        .map((f) => _DriveFileMeta(
              id: (f['id'] ?? '').toString(),
              name: (f['name'] ?? '').toString(),
              modifiedTime:
                  DateTime.tryParse((f['modifiedTime'] ?? '').toString()),
            ))
        .where((f) => f.id.isNotEmpty)
        .toList();
  }

  Future<Uint8List> _downloadFileBytes(
    String fileId,
    Map<String, String> authHeaders,
  ) async {
    final uri = Uri.parse(
      'https://www.googleapis.com/drive/v3/files/$fileId?alt=media',
    );
    final res = await http
        .get(uri, headers: authHeaders)
        .timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw Exception('Drive download failed (HTTP ${res.statusCode})');
    }
    return res.bodyBytes;
  }

  Future<String> _createAppDataFile({
    required String fileName,
    required String contentType,
    required Uint8List bytes,
    required Map<String, String> authHeaders,
  }) async {
    final boundary =
        'scentora_${DateTime.now().microsecondsSinceEpoch}';
    final body = buildMultipartRelatedBody(
      boundary: boundary,
      metadata: {
        'name': fileName,
        'parents': ['appDataFolder'],
      },
      contentType: contentType,
      contentBytes: bytes,
    );
    final uri = Uri.parse(
      'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart&fields=id',
    );
    final res = await http
        .post(
          uri,
          headers: {
            ...authHeaders,
            'Content-Type': 'multipart/related; boundary=$boundary',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Drive upload failed (HTTP ${res.statusCode})');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    return (json['id'] ?? '').toString();
  }

  Future<void> _updateAppDataFile({
    required String fileId,
    required String contentType,
    required Uint8List bytes,
    required Map<String, String> authHeaders,
  }) async {
    final uri = Uri.parse(
      'https://www.googleapis.com/upload/drive/v3/files/$fileId?uploadType=media',
    );
    final res = await http
        .patch(
          uri,
          headers: {
            ...authHeaders,
            'Content-Type': contentType,
          },
          body: bytes,
        )
        .timeout(const Duration(seconds: 30));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Drive update failed (HTTP ${res.statusCode})');
    }
  }

  Future<void> _deleteDriveFile(
    String fileId,
    Map<String, String> authHeaders,
  ) async {
    try {
      final uri = Uri.parse(
        'https://www.googleapis.com/drive/v3/files/$fileId',
      );
      await http
          .delete(uri, headers: authHeaders)
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  /// Checks if a Scentora backup exists in the signed-in user's Google Drive
  /// `appDataFolder` and returns its summary without downloading photos yet.
  Future<CloudBackupSummary?> fetchBackupSummary({String? webClientId}) async {
    final headers = await _getAuthHeaders(webClientId: webClientId);
    final files = await _listAppDataFiles(headers);
    _DriveFileMeta? backupMeta;
    for (final f in files) {
      if (f.name == backupFileName) {
        backupMeta = f;
        break;
      }
    }
    if (backupMeta == null) return null;

    final rawBytes = await _downloadFileBytes(backupMeta.id, headers);
    final payload =
        jsonDecode(utf8.decode(rawBytes)) as Map<String, dynamic>;
    final perfumes = (payload['perfumes'] as List<dynamic>? ?? const []);
    final shelves = (payload['closetShelves'] as List<dynamic>? ?? const []);
    final cloudPhotos =
        (payload['cloudPhotos'] as Map<String, dynamic>? ?? const {});

    return CloudBackupSummary(
      fileId: backupMeta.id,
      modifiedTime: backupMeta.modifiedTime,
      perfumeCount: perfumes.length,
      shelfCount: shelves.length,
      photoCount: cloudPhotos.length,
      payload: payload,
    );
  }

  /// Uploads the complete wardrobe JSON AND incrementally syncs every personal
  /// perfume bottle photo + real closet shelf photo into Google Drive `appDataFolder`.
  Future<CloudSyncStats> uploadWardrobeAndPhotos(
    Map<String, dynamic> fullPayload, {
    String? webClientId,
  }) async {
    final headers = await _getAuthHeaders(webClientId: webClientId);
    final existingFiles = await _listAppDataFiles(headers);
    final byName = <String, _DriveFileMeta>{
      for (final f in existingFiles) f.name: f,
    };

    // Deep-copy mutable payload so we don't mutate caller maps
    final payload =
        jsonDecode(jsonEncode(fullPayload)) as Map<String, dynamic>;
    final cloudPhotos = <String, String>{};
    final activePhotoNames = <String>{};
    int uploaded = 0;
    int reused = 0;

    Future<void> syncPhotoField({
      required String kind,
      required String entityId,
      required Map<String, dynamic> targetMap,
      required String fieldKey,
    }) async {
      final path = targetMap[fieldKey]?.toString();
      if (!isLocalPersonalPhoto(path)) return;
      final bytes = await readLocalPhotoBytes(path!);
      if (bytes == null || bytes.isEmpty) return;

      // Guard against accidentally uploading an uncompressed huge image (> 4 MB)
      if (bytes.length > 4 * 1024 * 1024) return;

      final fp = computePhotoFingerprint(bytes);
      final cloudName =
          '$_photoPrefix${kind}_${_sanitizeId(entityId)}_$fp.jpg';
      final mapKey = '$kind:$entityId';
      activePhotoNames.add(cloudName);

      final existing = byName[cloudName];
      String driveId;
      if (existing != null) {
        driveId = existing.id;
        reused++;
      } else {
        driveId = await _createAppDataFile(
          fileName: cloudName,
          contentType: 'image/jpeg',
          bytes: bytes,
          authHeaders: headers,
        );
        uploaded++;
      }
      cloudPhotos[mapKey] = driveId;
      // Keep JSON lightweight by storing symbolic cloud pointer instead of raw path/base64
      targetMap[fieldKey] = 'cloud_photo:$mapKey';
    }

    // 1. Sync personal perfume photos
    final perfumes = (payload['perfumes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    for (final p in perfumes) {
      final id = (p['id'] ?? '').toString();
      if (id.isEmpty) continue;
      await syncPhotoField(
        kind: 'perfume',
        entityId: id,
        targetMap: p,
        fieldKey: 'imagePath',
      );
    }

    // 2. Sync real closet shelf background photos
    final shelves = (payload['closetShelves'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    for (final sh in shelves) {
      final id = (sh['id'] ?? '').toString();
      if (id.isEmpty) continue;
      await syncPhotoField(
        kind: 'shelf',
        entityId: id,
        targetMap: sh,
        fieldKey: 'photoPath',
      );
    }

    payload['cloudPhotos'] = cloudPhotos;
    payload['syncedAt'] = DateTime.now().toIso8601String();

    final jsonBytes = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
    final existingBackup = byName[backupFileName];
    if (existingBackup != null) {
      await _updateAppDataFile(
        fileId: existingBackup.id,
        contentType: 'application/json; charset=UTF-8',
        bytes: jsonBytes,
        authHeaders: headers,
      );
    } else {
      await _createAppDataFile(
        fileName: backupFileName,
        contentType: 'application/json; charset=UTF-8',
        bytes: jsonBytes,
        authHeaders: headers,
      );
    }

    // 3. Prune obsolete/replaced photo files from appDataFolder to keep Drive clean
    for (final f in existingFiles) {
      if (f.name.startsWith(_photoPrefix) &&
          !activePhotoNames.contains(f.name)) {
        await _deleteDriveFile(f.id, headers);
      }
    }

    return CloudSyncStats(
      perfumeCount: perfumes.length,
      photosUploaded: uploaded,
      photosReused: reused,
      syncedAt: DateTime.now(),
    );
  }

  /// Downloads all personal bottle & shelf photos referenced in [summary]
  /// and resolves their local file paths (Android) or data URIs (Web) so the
  /// returned JSON payload is ready for immediate import!
  Future<Map<String, dynamic>> hydrateBackupWithPhotos(
    CloudBackupSummary summary, {
    String? webClientId,
    void Function(int done, int total)? onPhotoProgress,
  }) async {
    final headers = await _getAuthHeaders(webClientId: webClientId);
    final payload =
        jsonDecode(jsonEncode(summary.payload)) as Map<String, dynamic>;
    final cloudPhotosRaw =
        (payload['cloudPhotos'] as Map<String, dynamic>? ?? const {});
    final entries = cloudPhotosRaw.entries.toList();
    final resolvedPaths = <String, String>{};

    for (int i = 0; i < entries.length; i++) {
      final key = entries[i].key;
      final fileId = entries[i].value.toString();
      if (fileId.isEmpty) continue;
      try {
        final bytes = await _downloadFileBytes(fileId, headers);
        final safeName =
            'cloud_${_sanitizeId(key)}_${_sanitizeId(fileId)}.jpg';
        final localPath = await persistRestoredPhotoBytes(bytes, safeName);
        if (localPath != null && localPath.isNotEmpty) {
          resolvedPaths[key] = localPath;
        }
      } catch (_) {
        // Non-fatal: continue restoring other photos & all perfume data
      }
      onPhotoProgress?.call(i + 1, entries.length);
    }

    // Re-attach resolved photo paths to perfumes
    final perfumes = (payload['perfumes'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    for (final p in perfumes) {
      final id = (p['id'] ?? '').toString();
      final key = 'perfume:$id';
      if (resolvedPaths.containsKey(key)) {
        p['imagePath'] = resolvedPaths[key];
      } else if ((p['imagePath']?.toString() ?? '').startsWith('cloud_photo:')) {
        p['imagePath'] = null;
      }
    }

    // Re-attach resolved photo paths to closet shelves
    final shelves = (payload['closetShelves'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    for (final sh in shelves) {
      final id = (sh['id'] ?? '').toString();
      final key = 'shelf:$id';
      if (resolvedPaths.containsKey(key)) {
        sh['photoPath'] = resolvedPaths[key];
      } else if ((sh['photoPath']?.toString() ?? '').startsWith('cloud_photo:')) {
        sh['photoPath'] = null;
      }
    }

    return payload;
  }
}
