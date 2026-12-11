import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'premium_ui.dart';
import 'tool_widgets.dart';

class _CountryCodeRecord {
  const _CountryCodeRecord({
    required this.country,
    required this.rawCode,
    required this.prefixes,
  });

  final String country;
  final String rawCode;
  final List<String> prefixes;
}

/// Identify the country dialing code of an international phone number
/// using the bundled country-code dataset.
class CountryCodeScreen extends StatefulWidget {
  const CountryCodeScreen({super.key});

  @override
  State<CountryCodeScreen> createState() => _CountryCodeScreenState();
}

class _CountryCodeScreenState extends State<CountryCodeScreen> {
  static const _assetPath = 'assets/data/country_code_image_mapping.csv';

  final _controller = TextEditingController();
  final List<_CountryCodeRecord> _records = [];

  bool _loading = true;
  String? _errorMessage;
  List<_CountryCodeRecord> _matches = const [];
  String _normalizedInput = '';

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    try {
      final rawCsv = await rootBundle.loadString(_assetPath);
      final lines = const LineSplitter().convert(rawCsv);
      final output = <_CountryCodeRecord>[];

      for (var i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;
        final cols = _parseCsvLine(line);
        if (cols.length < 2) continue;

        final country = cols[0].trim();
        final rawCode = cols[1].trim();
        final prefixes = _extractPrefixes(rawCode);
        if (country.isEmpty || rawCode.isEmpty || prefixes.isEmpty) continue;

        output.add(
          _CountryCodeRecord(
            country: country,
            rawCode: rawCode,
            prefixes: prefixes,
          ),
        );
      }

      if (output.isEmpty) throw Exception('Country code dataset is empty.');
      if (!mounted) return;
      setState(() {
        _records
          ..clear()
          ..addAll(output);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Failed to load country code data.';
      });
    }
  }

  List<String> _parseCsvLine(String line) {
    final out = <String>[];
    final buffer = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < line.length; i++) {
      final ch = line[i];
      if (ch == '"') {
        final nextIsQuote = i + 1 < line.length && line[i + 1] == '"';
        if (inQuotes && nextIsQuote) {
          buffer.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
        continue;
      }
      if (ch == ',' && !inQuotes) {
        out.add(buffer.toString());
        buffer.clear();
        continue;
      }
      buffer.write(ch);
    }
    out.add(buffer.toString());
    return out;
  }

  List<String> _extractPrefixes(String rawCode) {
    final prefixes = <String>{};
    final primary = RegExp(r'\d{1,3}').firstMatch(rawCode)?.group(0);
    if (primary != null && primary.isNotEmpty) prefixes.add(primary);

    for (final match in RegExp(
      r'assigned\s*(\d{1,4})',
      caseSensitive: false,
    ).allMatches(rawCode)) {
      final assigned = match.group(1);
      if (assigned != null && assigned.isNotEmpty) prefixes.add(assigned);
    }
    return prefixes.toList();
  }

  void _check() {
    FocusScope.of(context).unfocus();
    var digits = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('00')) digits = digits.substring(2);

    if (digits.isEmpty) {
      setState(() {
        _matches = const [];
        _normalizedInput = '';
        _errorMessage = 'Please enter a phone number with country code.';
      });
      return;
    }

    final scored = <(int, _CountryCodeRecord)>[];
    for (final record in _records) {
      var best = 0;
      for (final prefix in record.prefixes) {
        if (digits.startsWith(prefix) && prefix.length > best) {
          best = prefix.length;
        }
      }
      if (best > 0) scored.add((best, record));
    }
    scored.sort((a, b) => b.$1.compareTo(a.$1));

    setState(() {
      _errorMessage = null;
      _normalizedInput = digits;
      _matches = [for (final entry in scored.take(10)) entry.$2];
    });
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Check Country Code',
      subtitle: 'International dialing code lookup',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          PremiumTextField(
            controller: _controller,
            hintText: 'Enter number e.g. +92 333 1234567',
            prefixIcon: Icons.public_rounded,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _check(),
          ),
          const SizedBox(height: 14),
          GradientActionButton(
            label: 'Check Code',
            icon: Icons.search_rounded,
            height: 52,
            compact: true,
            onPressed: _loading ? null : _check,
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Center(child: PremiumLoadingIndicator(size: 52))
          else if (_errorMessage != null)
            ToolMessageState(
              icon: Icons.error_outline_rounded,
              title: 'Could not check',
              message: _errorMessage!,
            )
          else if (_normalizedInput.isNotEmpty && _matches.isEmpty)
            const ToolMessageState(
              icon: Icons.search_off_rounded,
              title: 'No country found',
              message:
                  'No dialing code matches this number. Make sure it '
                  'starts with the country code (e.g. 92 for Pakistan).',
            )
          else if (_matches.isNotEmpty) ...[
            PremiumSectionTitle(
              title: 'Best match',
              subtitle: 'Matches for +$_normalizedInput',
            ),
            const SizedBox(height: 10),
            InfoRowsCard(
              rows: [
                ('Country', _matches.first.country),
                ('Dial code', '+${_matches.first.rawCode}'),
              ],
            ),
            if (_matches.length > 1) ...[
              const SizedBox(height: 14),
              const PremiumSectionTitle(title: 'Other possible matches'),
              const SizedBox(height: 10),
              for (final match in _matches.skip(1)) ...[
                InfoRowsCard(
                  rows: [
                    ('Country', match.country),
                    ('Dial code', '+${match.rawCode}'),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
        ],
      ),
    );
  }
}
