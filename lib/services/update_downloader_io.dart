import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Streams an APK from [url] to the app's temporary cache directory and returns
/// the local file path ready for Android's FileProvider package installer.
Future<String?> downloadApkFile(
  String url, {
  required void Function(double progress) onProgress,
}) async {
  final client = http.Client();
  IOSink? sink;
  try {
    final request = http.Request('GET', Uri.parse(url));
    request.headers['User-Agent'] = 'Scentora-App';
    request.headers['Accept'] = 'application/octet-stream';

    final response = await client.send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Download failed (HTTP ${response.statusCode})');
    }

    final totalBytes = response.contentLength ?? -1;
    final dir = await getTemporaryDirectory();
    final apkFile = File('${dir.path}${Platform.pathSeparator}Scentora-update.apk');
    if (await apkFile.exists()) {
      await apkFile.delete();
    }

    sink = apkFile.openWrite();
    int received = 0;
    await for (final chunk in response.stream) {
      sink.add(chunk);
      received += chunk.length;
      if (totalBytes > 0) {
        onProgress((received / totalBytes).clamp(0.0, 1.0));
      } else {
        // Fallback smooth indicator if Content-Length header is missing
        final est = (received / (25 * 1024 * 1024)).clamp(0.05, 0.95);
        onProgress(est);
      }
    }
    await sink.flush();
    await sink.close();
    sink = null;
    onProgress(1.0);
    return apkFile.path;
  } finally {
    try {
      await sink?.close();
    } catch (_) {}
    client.close();
  }
}
