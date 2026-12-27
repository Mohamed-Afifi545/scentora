import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'update_downloader_stub.dart'
    if (dart.library.io) 'update_downloader_io.dart' as downloader;

enum UpdateCheckStatus {
  updateAvailable,
  upToDate,
  noReleases,
  error,
}

class AppUpdateInfo {
  final String latestVersion;
  final String currentVersion;
  final String tagName;
  final String releaseName;
  final String changelog;
  final String? apkDownloadUrl;
  final int? apkSizeBytes;
  final String htmlReleaseUrl;
  final DateTime? publishedAt;

  const AppUpdateInfo({
    required this.latestVersion,
    required this.currentVersion,
    required this.tagName,
    required this.releaseName,
    required this.changelog,
    required this.htmlReleaseUrl,
    this.apkDownloadUrl,
    this.apkSizeBytes,
    this.publishedAt,
  });

  String get apkSizeLabel {
    final bytes = apkSizeBytes;
    if (bytes == null || bytes <= 0) return '';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

class UpdateCheckResult {
  final UpdateCheckStatus status;
  final String currentVersion;
  final AppUpdateInfo? update;
  final String? errorMessage;

  const UpdateCheckResult({
    required this.status,
    required this.currentVersion,
    this.update,
    this.errorMessage,
  });
}

/// Checks GitHub Releases for newer versions of Scentora, downloads the signed
/// `Scentora.apk` asset with live progress, and launches Android's native
/// in-place APK installer (preserving all saved perfumes & settings).
class UpdateService {
  static const String defaultRepo = 'Mohamed-Afifi545/scentora';
  static const String fallbackVersion = '1.2.2';
  static const MethodChannel _channel = MethodChannel('scentora/updater');

  /// Strips leading `v`/`V`, build metadata (`+1`), and pre-release tags.
  static String normalizeVersion(String raw) {
    return raw
        .trim()
        .replaceFirst(RegExp(r'^[vV]+'), '')
        .split('+')
        .first
        .split('-')
        .first
        .trim();
  }

  /// Compares two semantic version strings (e.g. `v1.2.0` vs `1.1.9`).
  /// Returns `> 0` if [a] > [b], `< 0` if [a] < [b], `0` if equal.
  static int compareVersions(String a, String b) {
    final partsA = normalizeVersion(a)
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final partsB = normalizeVersion(b)
        .split('.')
        .map((s) => int.tryParse(s) ?? 0)
        .toList();
    final maxLen = math.max(partsA.length, partsB.length);
    for (int i = 0; i < maxLen; i++) {
      final va = i < partsA.length ? partsA[i] : 0;
      final vb = i < partsB.length ? partsB[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  static bool isNewerVersion(String latest, String current) {
    return compareVersions(latest, current) > 0;
  }

  /// Normalizes either `owner/repo` or a full GitHub URL into `owner/repo`.
  static String sanitizeRepo(String raw) {
    var cleaned = raw.trim();
    if (cleaned.isEmpty) return defaultRepo;
    cleaned = cleaned.replaceFirst(RegExp(r'^https?://(www\.)?github\.com/'), '');
    cleaned = cleaned.replaceFirst(RegExp(r'\.git$'), '');
    cleaned = cleaned.replaceAll(RegExp(r'^/+|/+$'), '');
    final segments = cleaned.split('/').where((s) => s.isNotEmpty).toList();
    if (segments.length >= 2) {
      return '${segments[0]}/${segments[1]}';
    }
    return defaultRepo;
  }

  /// Reads the installed app version from Android PackageManager (or fallback on Web).
  static Future<String> getCurrentVersion() async {
    if (kIsWeb) return fallbackVersion;
    try {
      final version = await _channel.invokeMethod<String>('getAppVersion');
      if (version != null && version.trim().isNotEmpty) {
        return normalizeVersion(version);
      }
    } catch (_) {}
    return fallbackVersion;
  }

  /// Queries GitHub Releases API (`releases/latest`) for [repo].
  static Future<UpdateCheckResult> checkForUpdate({
    required String repo,
  }) async {
    final currentVersion = await getCurrentVersion();
    final cleanRepo = sanitizeRepo(repo);
    final uri = Uri.parse(
      'https://api.github.com/repos/$cleanRepo/releases/latest',
    );

    try {
      final res = await http.get(
        uri,
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'Scentora-App/$fallbackVersion',
        },
      ).timeout(const Duration(seconds: 12));

      if (res.statusCode == 404) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.noReleases,
          currentVersion: currentVersion,
        );
      }
      if (res.statusCode != 200) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.error,
          currentVersion: currentVersion,
          errorMessage: 'GitHub HTTP ${res.statusCode}',
        );
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] ?? '').toString().trim();
      final latestVersion = normalizeVersion(tagName);
      if (latestVersion.isEmpty) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.noReleases,
          currentVersion: currentVersion,
        );
      }

      if (!isNewerVersion(latestVersion, currentVersion)) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.upToDate,
          currentVersion: currentVersion,
        );
      }

      final assets = (data['assets'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      Map<String, dynamic>? chosenApk;
      for (final a in assets) {
        final name = (a['name'] ?? '').toString().toLowerCase();
        if (name == 'scentora.apk') {
          chosenApk = a;
          break;
        }
      }
      chosenApk ??= assets.cast<Map<String, dynamic>?>().firstWhere(
            (a) {
              final name = (a?['name'] ?? '').toString().toLowerCase();
              return name.endsWith('.apk') && name.contains('arm64');
            },
            orElse: () => null,
          );
      chosenApk ??= assets.cast<Map<String, dynamic>?>().firstWhere(
            (a) => (a?['name'] ?? '').toString().toLowerCase().endsWith('.apk'),
            orElse: () => null,
          );

      final htmlUrl = (data['html_url'] ??
              'https://github.com/$cleanRepo/releases/latest')
          .toString();
      final releaseName = (data['name'] ?? '').toString().trim().isNotEmpty
          ? data['name'].toString().trim()
          : 'Scentora v$latestVersion';
      final changelog = (data['body'] ?? '').toString().trim();
      final publishedRaw = (data['published_at'] ?? '').toString();

      return UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        currentVersion: currentVersion,
        update: AppUpdateInfo(
          latestVersion: latestVersion,
          currentVersion: currentVersion,
          tagName: tagName,
          releaseName: releaseName,
          changelog: changelog,
          apkDownloadUrl: chosenApk?['browser_download_url']?.toString(),
          apkSizeBytes: (chosenApk?['size'] as num?)?.toInt(),
          htmlReleaseUrl: htmlUrl,
          publishedAt: DateTime.tryParse(publishedRaw),
        ),
      );
    } catch (e) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        currentVersion: currentVersion,
        errorMessage: e.toString(),
      );
    }
  }

  /// Downloads the APK asset and opens Android's native installer sheet.
  /// Returns `true` when Android's install prompt has been launched.
  static Future<bool> downloadAndInstall(
    AppUpdateInfo info, {
    required void Function(double progress) onProgress,
  }) async {
    if (kIsWeb) return false;
    final url = info.apkDownloadUrl;
    if (url == null || url.isEmpty) return false;
    final path = await downloader.downloadApkFile(url, onProgress: onProgress);
    if (path == null || path.isEmpty) return false;
    final ok = await _channel.invokeMethod<bool>('installApk', {
      'filePath': path,
    });
    return ok ?? false;
  }
}
