import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'premium_ui.dart';
import 'speed_test_api.dart';
import 'tool_widgets.dart';

/// Internet speed test: ping, download and upload against the backend
/// speed routes (with the Cloudflare edge fallback inside the API).
class SpeedTestScreen extends StatefulWidget {
  const SpeedTestScreen({super.key});

  @override
  State<SpeedTestScreen> createState() => _SpeedTestScreenState();
}

class _SpeedTestScreenState extends State<SpeedTestScreen> {
  bool _running = false;
  String _phase = '';
  double _progress = 0;
  int? _pingMs;
  double? _downloadMbps;
  double? _uploadMbps;
  String? _errorMessage;
  CancelToken? _cancelToken;

  @override
  void dispose() {
    _cancelToken?.cancel('User left the speed test.');
    super.dispose();
  }

  Future<void> _run() async {
    if (_running) return;
    _cancelToken = CancelToken();
    setState(() {
      _running = true;
      _phase = 'Pinging…';
      _progress = 0;
      _pingMs = null;
      _downloadMbps = null;
      _uploadMbps = null;
      _errorMessage = null;
    });

    try {
      final ping = await SpeedTestApi.ping();
      if (!mounted) return;
      setState(() {
        _pingMs = ping;
        _phase = 'Download test…';
      });

      final download = await SpeedTestApi.testDownload(
        cancelToken: _cancelToken,
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value);
        },
      );
      if (!mounted) return;
      setState(() {
        _downloadMbps = download.speedMbps;
        _phase = 'Upload test…';
        _progress = 0;
      });

      final upload = await SpeedTestApi.testUpload(
        cancelToken: _cancelToken,
        onProgress: (value) {
          if (!mounted) return;
          setState(() => _progress = value);
        },
      );
      if (!mounted) return;
      setState(() {
        _uploadMbps = upload.speedMbps;
        _phase = 'Done';
        _progress = 1;
      });
    } catch (error) {
      if (!mounted) return;
      if (error is DioException && CancelToken.isCancel(error)) {
        setState(() => _phase = 'Cancelled');
      } else {
        setState(() {
          _errorMessage =
              'Speed test failed. Check your internet connection and try again.';
          _phase = '';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          if (_errorMessage == null && _phase != 'Cancelled') _phase = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'Internet Speed Test',
      subtitle: 'Ping, download & upload speed',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        children: [
          NeumorphicSurface(
            radius: 26,
            depth: 6,
            color: AppColors.surfaceBright,
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const Icon(
                  Icons.speed_rounded,
                  color: AppColors.primary,
                  size: 44,
                ),
                const SizedBox(height: 10),
                Text(
                  _downloadMbps == null
                      ? '— Mbps'
                      : SpeedTestApi.formatMbps(_downloadMbps!),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _phase.isEmpty ? 'Download speed' : _phase,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (_running) ...[
                  const SizedBox(height: 16),
                  LinearProgressIndicator(value: _progress.clamp(0, 1)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ResultTile(
                  label: 'PING',
                  value: _pingMs == null ? '-- ms' : '$_pingMs ms',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ResultTile(
                  label: 'DOWNLOAD',
                  value: _downloadMbps == null
                      ? '--'
                      : SpeedTestApi.formatMbps(_downloadMbps!),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ResultTile(
                  label: 'UPLOAD',
                  value: _uploadMbps == null
                      ? '--'
                      : SpeedTestApi.formatMbps(_uploadMbps!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          GradientActionButton(
            label: _running ? 'Testing…' : 'Start Speed Test',
            icon: Icons.play_arrow_rounded,
            height: 54,
            compact: true,
            onPressed: _running ? null : _run,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 16),
            ToolMessageState(
              icon: Icons.cloud_off_rounded,
              title: 'Test failed',
              message: _errorMessage!,
              actionLabel: 'Try again',
              onAction: _run,
            ),
          ],
          const SizedBox(height: 14),
          const Text(
            'Results are measured against our speed servers and vary with '
            'network load, signal and server distance.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return NeumorphicInset(
      radius: 18,
      depth: 4,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
