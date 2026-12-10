import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../core/format.dart';
import '../data/store.dart';

/// Zaxira: barcha ma'lumotni JSON fayl qilib ulashish (Telegram, Drive...) va qaytarish.
class Backup {
  static Future<void> export(AppStore store) async {
    final bytes = Uint8List.fromList(utf8.encode(store.exportJson()));
    final name = 'tartibchim-${F.key(DateTime.now())}.json';
    await SharePlus.instance.share(ShareParams(
      files: [XFile.fromData(bytes, name: name, mimeType: 'application/json')],
      fileNameOverrides: [name],
      title: 'Tartibchim zaxirasi',
    ));
  }

  /// true: tiklandi, false: fayl tanlanmadi. Xato bo'lsa, istisno tashlaydi.
  static Future<bool> import(AppStore store) async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return false;
    final text = utf8.decode(await files.first.readAsBytes());
    await store.importJson(text);
    return true;
  }
}
