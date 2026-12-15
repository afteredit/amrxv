import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Writes a JSON export of the local database into the platform documents
/// directory and returns the absolute path.
Future<String> writeExportFile(Map<String, Object?> payload) async {
  // Seed with a usable fallback so the variable is definitely assigned even
  // if path_provider throws on an exotic platform.
  Directory dir = Directory.systemTemp;
  try {
    if (Platform.isAndroid) {
      dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    } else {
      dir = await getApplicationSupportDirectory();
    }
  } catch (_) {
    // keep the temp fallback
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

/// Lists the JSON exports [writeExportFile] has produced, newest first.
Future<List<String>> listExportFiles() async {
  Directory dir = Directory.systemTemp;
  try {
    if (Platform.isAndroid) {
      dir = await getExternalStorageDirectory() ??
          await getApplicationDocumentsDirectory();
    } else {
      dir = await getApplicationSupportDirectory();
    }
  } catch (_) {
    return const [];
  }
  try {
    return dir
        .listSync()
        .whereType<File>()
        .map((f) => f.path)
        .where((p) =>
            p.endsWith('.json') && p.contains('amir_os_export_'))
        .toList()
      ..sort((a, b) => b.compareTo(a));
  } catch (_) {
    return const [];
  }
}

/// Reads one export file back into a map.
Future<Map<String, Object?>> readExportFile(String path) async {
  final raw = await File(path).readAsString();
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('ساختار فایل نامعتبر است');
  }
  return decoded;
}
