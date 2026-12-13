import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Writes a JSON export of the local database into the platform documents
/// directory and returns the absolute path.
Future<String> writeExportFile(Map<String, Object?> payload) async {
  final Directory dir;
  try {
    if (Platform.isAndroid) {
      dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    } else {
      dir = await getApplicationSupportDirectory();
    }
  } catch (_) {
    dir = Directory.systemTemp;
  }
  final ts = DateTime.now()
      .toIso8601String()
      .replaceAll(':', '-')
      .split('.')
      .first;
  final file = File(p.join(dir.path, 'amir_os_export_$ts.json'));
  await file.writeAsString(
    const JsonEncoder.withIndent('  ').convert(payload),
    flush: true,
  );
  return file.path;
}
