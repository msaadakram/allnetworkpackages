import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Stores generated search-report PDFs inside the app's documents
/// directory so users can re-open/share them later from "Saved Reports".
class SavedReport {
  final String filename;
  final String query;
  final int totalRecords;
  final DateTime savedAt;
  final int sizeBytes;

  const SavedReport({
    required this.filename,
    required this.query,
    required this.totalRecords,
    required this.savedAt,
    required this.sizeBytes,
  });
}

class SavedReportsRepository {
  SavedReportsRepository._();
  static final SavedReportsRepository instance = SavedReportsRepository._();

  Future<Directory> _reportsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/reports');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String buildFilename(String query, int totalRecords, DateTime now) {
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
    final safeQuery = query.replaceAll(RegExp(r'[^0-9]'), '');
    final q = safeQuery.isEmpty ? 'report' : safeQuery;
    return 'search_${q}_${totalRecords}rec_$stamp.pdf';
  }

  Future<File> saveReport({
    required Uint8List bytes,
    required String query,
    required int totalRecords,
  }) async {
    final dir = await _reportsDir();
    final file = File(
      '${dir.path}/${buildFilename(query, totalRecords, DateTime.now())}',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Parses `search_<query>_<n>rec_<stamp>.pdf` back into metadata.
  SavedReport? _parse(FileSystemEntity e) {
    if (e is! File || !e.path.endsWith('.pdf')) return null;
    final name = e.path.split('/').last;
    final m = RegExp(r'^search_(.*)_(\d+)rec_(\d{8}_\d{6})\.pdf$')
        .firstMatch(name);
    if (m == null) return null;
    final stamp = m.group(3)!; // yyyyMMdd_HHmmss
    final dt = DateTime.tryParse(
          '${stamp.substring(0, 4)}-${stamp.substring(4, 6)}-'
          '${stamp.substring(6, 8)}T${stamp.substring(9, 11)}:'
          '${stamp.substring(11, 13)}:${stamp.substring(13, 15)}',
        ) ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return SavedReport(
      filename: name,
      query: m.group(1)!,
      totalRecords: int.tryParse(m.group(2)!) ?? 0,
      savedAt: dt,
      sizeBytes: e.statSync().size,
    );
  }

  Future<List<SavedReport>> listReports() async {
    final dir = await _reportsDir();
    final items = dir
        .listSync()
        .map(_parse)
        .whereType<SavedReport>()
        .toList()
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return items;
  }

  Future<Uint8List> readReport(String filename) async {
    final dir = await _reportsDir();
    return File('${dir.path}/$filename').readAsBytes();
  }

  Future<void> deleteReport(String filename) async {
    final dir = await _reportsDir();
    final f = File('${dir.path}/$filename');
    if (await f.exists()) await f.delete();
  }

  Future<int> count() async => (await listReports()).length;
}
