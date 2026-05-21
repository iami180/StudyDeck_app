import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class ImageStorage {
  static const _receiptsDir = 'receipts';

  Future<String> saveReceiptImage(File source) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, _receiptsDir));
    if (!await dir.exists()) await dir.create(recursive: true);
    final name = '${const Uuid().v4()}${p.extension(source.path)}';
    final dest = File(p.join(dir.path, name));
    await source.copy(dest.path);
    return p.join(_receiptsDir, name);
  }

  Future<String> fullPath(String relative) async {
    final docs = await getApplicationDocumentsDirectory();
    return p.join(docs.path, relative);
  }

  Future<void> deleteIfExists(String? relative) async {
    if (relative == null) return;
    final full = await fullPath(relative);
    final file = File(full);
    if (await file.exists()) await file.delete();
  }
}
