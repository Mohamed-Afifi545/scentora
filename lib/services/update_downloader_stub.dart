/// Web stub — browsers cannot write an APK to disk or launch Android's package installer.
Future<String?> downloadApkFile(
  String url, {
  required void Function(double progress) onProgress,
}) async {
  return null;
}
