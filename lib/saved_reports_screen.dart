import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'app_theme.dart';
import 'premium_ui.dart';
import 'saved_reports_repository.dart';
import 'tool_widgets.dart';

/// Full-screen PDF preview with the system print/share actions
/// (mirrors the report preview in the SIM Owner Details app).
class ReportPreviewScreen extends StatelessWidget {
  const ReportPreviewScreen({
    required this.title,
    required this.bytes,
    super.key,
  });

  final String title;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Report Preview',
      subtitle: title,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: PdfPreview(
            build: (format) async => bytes,
            allowPrinting: true,
            allowSharing: true,
            canChangePageFormat: false,
            canChangeOrientation: false,
            pdfFileName: '$title.pdf',
          ),
        ),
      ),
    );
  }
}

class SavedReportsScreen extends StatefulWidget {
  const SavedReportsScreen({super.key});

  @override
  State<SavedReportsScreen> createState() => _SavedReportsScreenState();
}

class _SavedReportsScreenState extends State<SavedReportsScreen> {
  late Future<List<SavedReport>> _reportsFuture;

  @override
  void initState() {
    super.initState();
    _reportsFuture = SavedReportsRepository.instance.listReports();
  }

  Future<void> _open(SavedReport report) async {
    try {
      final bytes = await SavedReportsRepository.instance.readReport(
        report.filename,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ReportPreviewScreen(title: report.query, bytes: bytes),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Could not open this report.');
    }
  }

  Future<void> _delete(SavedReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete report?'),
        content: Text('Delete the saved report for ${report.query}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await SavedReportsRepository.instance.deleteReport(report.filename);
    if (!mounted) return;
    setState(() {
      _reportsFuture = SavedReportsRepository.instance.listReports();
    });
  }

  String _dateText(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Saved Reports',
      subtitle: 'Your saved SIM search PDFs',
      child: FutureBuilder<List<SavedReport>>(
        future: _reportsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: PremiumLoadingIndicator(size: 52));
          }
          if (snapshot.hasError) {
            return ToolMessageState(
              icon: Icons.cloud_off_rounded,
              title: 'Could not load reports',
              message: '${snapshot.error}',
              actionLabel: 'Retry',
              onAction: () => setState(() {
                _reportsFuture =
                    SavedReportsRepository.instance.listReports();
              }),
            );
          }
          final reports = snapshot.data ?? const <SavedReport>[];
          if (reports.isEmpty) {
            return const ToolMessageState(
              icon: Icons.folder_open_rounded,
              title: 'No saved reports yet',
              message:
                  'Run a SIM search and tap "Save PDF Report" to keep a '
                  'copy here.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NeumorphicSurface(
                  radius: 22,
                  depth: 5,
                  color: AppColors.surfaceBright,
                  padding: const EdgeInsets.all(16),
                  onTap: () => _open(report),
                  child: Row(
                    children: [
                      NeumorphicInset(
                        radius: 16,
                        depth: 4,
                        padding: const EdgeInsets.all(11),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: AppColors.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.query,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${report.totalRecords} record(s) • ${_dateText(report.savedAt)}',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PremiumIconButton(
                        icon: Icons.delete_outline_rounded,
                        tooltip: 'Delete report',
                        onPressed: () => _delete(report),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
