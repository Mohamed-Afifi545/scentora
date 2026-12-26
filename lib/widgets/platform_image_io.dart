import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

Widget? buildLocalFileImage(
  String path, {
  required double width,
  required double height,
  required double borderRadius,
}) {
  final file = File(path);
  if (!file.existsSync()) return null;
  return ClipRRect(
    borderRadius: BorderRadius.circular(borderRadius),
    child: Image.file(
      file,
      width: width,
      height: height,
      fit: BoxFit.cover,
    ),
  );
}

Future<String?> saveBytesToLocalFile(List<int> bytes, String filename) async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File('${dir.path}/$filename');
  await file.writeAsBytes(bytes);
  return file.path;
}

Future<Uint8List?> readLocalFileBytes(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}
