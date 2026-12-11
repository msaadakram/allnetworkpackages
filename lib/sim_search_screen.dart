import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'app_actions.dart';
import 'app_theme.dart';
import 'paid_lookup_screen.dart';
import 'premium_ui.dart';
import 'saved_reports_repository.dart';
import 'saved_reports_screen.dart';
import 'sim_search_api.dart';
import 'tool_widgets.dart';

typedef SimSearcher = Future<SimSearchResponse> Function(String query);

/// Search a mobile number or a CNIC against the SIM database backend
/// (same service the SIM Owner Details app uses). When no record is
/// found, the manual paid lookup service is offered instead — exactly
/// like the SIM Owner app.
class SimSearchScreen extends StatefulWidget {
  const SimSearchScreen({this.initialTab = 0, this.searcher, super.key});

  /// 0 = by mobile number, 1 = by CNIC.
  final int initialTab;

  /// Test seam (defaults to the real backend search in production).
  final SimSearcher? searcher;

  @override
  State<SimSearchScreen> createState() => _SimSearchScreenState();
}

class _SimSearchScreenState extends State<SimSearchScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _numberController = TextEditingController();
  final _cnicController = TextEditingController();

  bool _searching = false;
  bool _savingPdf = false;
  SimSearchResponse? _response;
  String? _errorMessage;
  String _lastQuery = '';
  int _lastTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _lastTabIndex = widget.initialTab.clamp(0, 1);
    _tabs = TabController(length: 2, vsync: this, initialIndex: _lastTabIndex)
      ..addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabs.index == _lastTabIndex) return;
    _lastTabIndex = _tabs.index;
    // Results belong to the tab that produced them; clear on switch.
    setState(() {
      _response = null;
      _errorMessage = null;
    });
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    _numberController.dispose();
    _cnicController.dispose();
    super.dispose();
  }

  String get _query =>
      _tabs.index == 1 ? _cnicController.text : _numberController.text;

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    final digits = _query.replaceAll(RegExp(r'[^0-9]'), '');
    final isCnic = _tabs.index == 1;

    if (isCnic && digits.length != 13) {
      showToolMessage(context, 'Please enter a valid 13-digit CNIC.');
      return;
    }
    if (!isCnic && (digits.length < 10 || digits.length > 13)) {
      showToolMessage(
        context,
        'Please enter a valid mobile number (e.g. 03xxxxxxxxx).',
      );
      return;
    }

    setState(() {
      _searching = true;
      _response = null;
      _errorMessage = null;
      _lastQuery = digits;
    });

    try {
      final searchFn = widget.searcher ?? SimSearchApi.search;
      final result = await searchFn(digits);
      if (!mounted) return;
      setState(() {
        _searching = false;
        _response = result;
      });
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '');
      if (_isNoRecordsError(message)) {
        // Same flow as the SIM Owner app: the free database has no
        // record for this query, so offer the paid manual lookup.
        _showNoRecords(digits);
        return;
      }
      setState(() {
        _searching = false;
        _errorMessage = message;
      });
    }
  }

  bool _isNoRecordsError(String message) {
    final lower = message.toLowerCase();
    return lower.contains('no record') || lower.contains('not found');
  }

  void _showNoRecords(String digits) {
    setState(() {
      _searching = false;
      _errorMessage = null;
      _lastQuery = digits;
      _response = SimSearchResponse(
        success: true,
        source: '',
        searchType: 'No Records Found',
        query: digits,
        cnic: '',
        data: const [],
      );
    });
  }

  Future<void> _savePdf() async {
    final response = _response;
    if (response == null || _savingPdf) return;
    setState(() => _savingPdf = true);
    try {
      final bytes = await _buildPdf(response);
      await SavedReportsRepository.instance.saveReport(
        bytes: bytes,
        query: _lastQuery,
        totalRecords: response.totalRecords,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReportPreviewScreen(title: _lastQuery, bytes: bytes),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      showToolMessage(context, 'Could not create the PDF report.');
    } finally {
      if (mounted) setState(() => _savingPdf = false);
    }
  }

  Future<Uint8List> _buildPdf(SimSearchResponse response) async {
    String safe(String value) => value.trim().isEmpty ? '-' : value.trim();
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'SIM Owner Report',
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 6),
            pw.Text('Query: ${_lastQuery}'),
            pw.Text('Records: ${response.totalRecords}'),
            if (response.cnic.isNotEmpty)
              pw.Text('Linked CNIC: ${response.cnic}'),
            pw.Text('Generated: ${DateTime.now()}'),
            pw.SizedBox(height: 14),
            pw.Divider(),
            for (final record in response.normalizedData) ...[
              pw.SizedBox(height: 10),
              pw.Text(
                safe(record.displayName),
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text('Number: ${safe(record.number)}'),
              pw.Text('Company: ${safe(record.company)}'),
              pw.Text('CNIC: ${safe(record.cnic)}'),
              pw.Text('Address: ${safe(record.address)}'),
              pw.Text('City: ${safe(record.city)}'),
              pw.Text('Province: ${safe(record.province)}'),
            ],
            pw.SizedBox(height: 18),
            pw.Divider(),
            pw.Text(
              'Source: SIM database search. Public-record disclaimer applies.',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  Future<void> _shareRecord(SimSearchRecord record) async {
    try {
      await AppActions.share(
        'SIM Owner Details',
        'SIM Owner Details\n\n'
            'Name: ${record.displayName}\n'
            'Number: ${record.number}\n'
            'Network: ${record.company}\n'
            'CNIC: ${record.cnic}\n'
            'Address: ${record.address}\n'
            'City: ${record.city}\n'
            'Province: ${record.province}',
      );
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'Sharing is not available right now.');
    }
  }

  void _openPaidLookup(String number) {
    final digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaidLookupScreen(
          initialNumber: RegExp(r'^03\d{9}$').hasMatch(digits) ? digits : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'SIM Owner Search',
      subtitle: 'Search by number or CNIC',
      actions: [
        PremiumIconButton(
          icon: Icons.folder_open_rounded,
          tooltip: 'Saved reports',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SavedReportsScreen()),
          ),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: NeumorphicSurface(
              radius: 20,
              depth: 5,
              color: AppColors.surfaceBright,
              padding: const EdgeInsets.all(6),
              child: TabBar(
                controller: _tabs,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.primaryBright,
                dividerColor: Colors.transparent,
                labelStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                tabs: const [
                  Tab(
                    icon: Icon(Icons.search_rounded, size: 19),
                    text: 'By Number',
                  ),
                  Tab(
                    icon: Icon(Icons.credit_card_rounded, size: 19),
                    text: 'By CNIC',
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _buildSearchTab(
                  isCnic: false,
                  controller: _numberController,
                  hint: 'Enter mobile number (03xxxxxxxxx)',
                ),
                _buildSearchTab(
                  isCnic: true,
                  controller: _cnicController,
                  hint: 'Enter 13-digit CNIC (without dashes)',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTab({
    required bool isCnic,
    required TextEditingController controller,
    required String hint,
  }) {
    final isActiveTab = (_tabs.index == 1) == isCnic;
    final response = isActiveTab ? _response : null;
    final records = response?.normalizedData ?? const <SimSearchRecord>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        PremiumTextField(
          controller: controller,
          hintText: hint,
          prefixIcon: isCnic
              ? Icons.credit_card_rounded
              : Icons.phone_iphone_rounded,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
        ),
        const SizedBox(height: 14),
        GradientActionButton(
          label: _searching ? 'Searching…' : 'Search',
          icon: Icons.search_rounded,
          height: 52,
          compact: true,
          onPressed: _searching ? null : _search,
        ),
        const SizedBox(height: 18),
        if (_searching)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(child: PremiumLoadingIndicator(size: 52)),
          )
        else if (_errorMessage != null && isActiveTab)
          ToolMessageState(
            icon: Icons.cloud_off_rounded,
            title: 'Search failed',
            message: _errorMessage!,
            actionLabel: 'Try again',
            onAction: _search,
          )
        else if (response != null && records.isEmpty)
          Column(
            children: [
              ToolMessageState(
                icon: Icons.search_off_rounded,
                title: 'No records found',
                message:
                    'No record for $_lastQuery was found in the free '
                    'database. Our team can find it manually with the '
                    'paid lookup below (JazzCash / Easypaisa).',
              ),
              const SizedBox(height: 6),
              GradientActionButton(
                label: 'Request a paid lookup',
                icon: Icons.support_agent_rounded,
                height: 50,
                compact: true,
                onPressed: () => _openPaidLookup(_lastQuery),
              ),
            ],
          )
        else if (response != null) ...[
          PremiumSectionTitle(
            title: '${records.length} record(s) found',
            subtitle: response.cnic.isEmpty
                ? 'Query: $_lastQuery'
                : 'Linked CNIC: ${response.cnic}',
          ),
          const SizedBox(height: 10),
          for (final record in records) ...[
            _RecordCard(
              record: record,
              onCall: record.number.isEmpty
                  ? null
                  : () async {
                      try {
                        await AppActions.dial(record.number);
                      } catch (_) {
                        if (!mounted) return;
                        showToolMessage(
                          context,
                          'No compatible app was found.',
                        );
                      }
                    },
              onCopy: () async {
                await Clipboard.setData(ClipboardData(text: record.number));
                if (!mounted) return;
                showToolMessage(context, 'Number copied.');
              },
              onShare: () => _shareRecord(record),
            ),
            const SizedBox(height: 12),
          ],
          GradientActionButton(
            label: _savingPdf ? 'Creating PDF…' : 'Save PDF Report',
            icon: Icons.picture_as_pdf_rounded,
            height: 50,
            compact: true,
            onPressed: _savingPdf ? null : _savePdf,
          ),
          const SizedBox(height: 14),
          const Text(
            'Records are returned by the SIM database service and may be '
            'incomplete or outdated. Please verify before relying on them.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ],
    );
  }
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.record,
    required this.onCall,
    required this.onCopy,
    required this.onShare,
  });

  final SimSearchRecord record;
  final VoidCallback? onCall;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    String value(String v) => v.trim().isEmpty ? '--' : v.trim();
    return NeumorphicSurface(
      radius: 23,
      depth: 5,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  value(record.displayName),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (record.company.isNotEmpty)
                PremiumBadge(
                  label: record.company.toUpperCase(),
                  color: AppColors.primary,
                ),
            ],
          ),
          const SizedBox(height: 12),
          InfoRowsCard(
            rows: [
              ('Number', record.number),
              ('CNIC', record.cnic),
              ('Network', record.company),
              ('Address', record.address),
              ('City', record.city),
              ('Province', record.province),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GradientActionButton(
                  label: 'Call',
                  icon: Icons.call_rounded,
                  height: 46,
                  compact: true,
                  onPressed: onCall,
                ),
              ),
              const SizedBox(width: 10),
              PremiumIconButton(
                icon: Icons.copy_rounded,
                tooltip: 'Copy number',
                onPressed: onCopy,
              ),
              const SizedBox(width: 10),
              PremiumIconButton(
                icon: Icons.share_rounded,
                tooltip: 'Share details',
                onPressed: onShare,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
