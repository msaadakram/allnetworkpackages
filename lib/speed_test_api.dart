import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'backend_config.dart';

/// Speed-test client.
///
/// Primary target is YOUR backend (`sim-db-backend`):
///   GET  /api/speed/download?bytes=N  -> N bytes of binary payload
///   POST /api/speed/upload            -> echoes { receivedBytes }
///   GET  /api/speed/ping              -> { pong: true, time }
///
/// Automatic fallback: if the backend deployment predates those routes
/// (it answers with the admin HTML page instead of bytes), the test
/// transparently retries against the Cloudflare speed-test edge, which
/// serves CORS-enabled payloads of exact size. The user never sees a
/// fake ~0 Mbps reading; a clear error appears only when truly offline.
///
/// Speed math: Mbps = (bytes * 8) / (seconds * 1e6)
class SpeedTestApi {
  SpeedTestApi._();

  static final String baseUrl = BackendConfig.baseUrl;
  static String get downloadUrl => '$baseUrl/api/speed/download';
  static String get uploadUrl => '$baseUrl/api/speed/upload';
  static String get pingUrl => '$baseUrl/api/speed/ping';

  // Public fallback edge (exact-size binary, `Access-Control-Allow-Origin: *`).
  static const String edgeBaseUrl = 'https://speed.cloudflare.com';
  static const String edgeDownloadUrl = '$edgeBaseUrl/__down';
  static const String edgeUploadUrl = '$edgeBaseUrl/__up';

  static const String _unavailable =
      'Speed test is temporarily unavailable. Please try again later.';
  static const String _interrupted =
      'Download was interrupted. Please try again on a stable connection.';

  /// Payload sizes used for each phase. Small enough for slow 3G, big
  /// enough for Wi-Fi to get a stable reading.
  static const int downloadBytes = 5 * 1024 * 1024; // 5 MB
  static const int uploadBytes = 2 * 1024 * 1024; // 2 MB
  static const int _warmupBytes = 256 * 1024; // 256 KB

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 60),
    ),
  );

  static double mbps(int bytes, Duration elapsed) {
    final seconds = elapsed.inMicroseconds / 1e6;
    if (seconds <= 0 || bytes <= 0) return 0;
    return (bytes * 8) / (seconds * 1e6);
  }

  static String formatMbps(double v) {
    if (v <= 0) return '0 Mbps';
    if (v >= 100) return '${v.toStringAsFixed(1)} Mbps';
    return '${v.toStringAsFixed(2)} Mbps';
  }

  /// Round-trip latency in ms (best of 3 pings). Falls back to the
  /// edge when the backend has no ping route.
  static Future<int> ping({int tries = 3}) async {
    try {
      return await _pingBackend(tries: tries);
    } on SpeedTestException {
      return await _pingEdge(tries: tries);
    }
  }

  static Future<int> _pingBackend({int tries = 3}) async {
    var best = 1 << 30;
    for (var i = 0; i < tries; i++) {
      final sw = Stopwatch()..start();
      final resp = await _dio.get(
        pingUrl,
        queryParameters: {
          'echo': '$i',
          't': DateTime.now().millisecondsSinceEpoch,
        },
      );
      sw.stop();
      final data = resp.data;
      if (data is! Map || data['pong'] != true) {
        throw const SpeedTestException(_unavailable);
      }
      best = min(best, sw.elapsedMilliseconds);
    }
    return best == (1 << 30) ? -1 : best;
  }

  static Future<int> _pingEdge({int tries = 3}) async {
    var best = 1 << 30;
    for (var i = 0; i < tries; i++) {
      final sw = Stopwatch()..start();
      final resp = await _dio.get<List<int>>(
        edgeDownloadUrl,
        queryParameters: {'bytes': 10000},
        options: Options(responseType: ResponseType.bytes),
      );
      sw.stop();
      if (resp.statusCode != 200 || (resp.data?.length ?? 0) < 10000) {
        throw const SpeedTestException(_unavailable);
      }
      best = min(best, sw.elapsedMilliseconds);
    }
    return best == (1 << 30) ? -1 : best;
  }

  /// Warm up DNS + TLS + TCP slow-start with a tiny unmeasured fetch.
  /// Best-effort: tries the backend first, then the edge.
  static Future<void> warmupConnection({CancelToken? cancelToken}) async {
    try {
      await _drain(
        _dio.get<ResponseBody>(
          downloadUrl,
          queryParameters: {
            'bytes': _warmupBytes,
            't': DateTime.now().millisecondsSinceEpoch,
          },
          options: Options(responseType: ResponseType.stream),
          cancelToken: cancelToken,
        ),
        cancelToken,
      );
      return;
    } catch (_) {
      // Fall through to edge warmup.
    }
    try {
      await _drain(
        _dio.get<ResponseBody>(
          edgeDownloadUrl,
          queryParameters: {'bytes': _warmupBytes},
          options: Options(responseType: ResponseType.stream),
          cancelToken: cancelToken,
        ),
        cancelToken,
      );
    } catch (_) {
      // Warmup is best-effort; real test still runs.
    }
  }

  static Future<void> _drain(
    Future<Response<ResponseBody>> future,
    CancelToken? cancelToken,
  ) async {
    final rs = await future.timeout(const Duration(seconds: 20));
    final stream = rs.data?.stream;
    if (stream == null) {
      throw const SpeedTestException('Empty response from speed server.');
    }
    await for (final _ in stream) {
      if (cancelToken?.isCancelled == true) break;
    }
  }

  /// Downloads [bytes], timing transfer (first-byte → last-byte) so
  /// DNS/TLS/TTFB are excluded — same methodology as browser speed tests.
  /// [onProgress] gets 0.0..1.0 fraction.
  static Future<SpeedTestPhaseResult> testDownload({
    int bytes = downloadBytes,
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _streamDownload(
        url: downloadUrl,
        // `t` cache-buster: prevents CDN/edge from serving a cached fast hit
        // (which would inflate) or a stale truncated hit (which deflates).
        query: {
          'bytes': bytes,
          't': DateTime.now().millisecondsSinceEpoch,
        },
        bytes: bytes,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    } on SpeedTestException {
      // Backend predates the speed routes → retry on the public edge.
      return await _streamDownload(
        url: edgeDownloadUrl,
        query: {'bytes': bytes},
        bytes: bytes,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    }
  }

  static Future<SpeedTestPhaseResult> _streamDownload({
    required String url,
    required Map<String, dynamic> query,
    required int bytes,
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final wall = Stopwatch()..start();
    final resp = await _dio.get<ResponseBody>(
      url,
      queryParameters: query,
      options: Options(responseType: ResponseType.stream),
      cancelToken: cancelToken,
    );
    // Guard: a stale backend answers with the admin SPA page (text/html)
    // instead of bytes. Fail fast instead of reporting fake ~0 Mbps.
    final contentType = resp.headers.value('content-type') ?? '';
    if (contentType.contains('text/html')) {
      throw const SpeedTestException(_unavailable);
    }
    final expected =
        int.tryParse(resp.headers.value('x-speed-bytes') ?? '') ??
            int.tryParse(resp.headers.value('content-length') ?? '') ??
            bytes;
    int received = 0;
    Stopwatch? transfer;
    var lastReport = 0.0;
    var lastReportTime = DateTime.now();
    final stream = resp.data?.stream;
    if (stream == null) {
      throw const SpeedTestException(_unavailable);
    }
    await for (final chunk in stream) {
      if (cancelToken?.isCancelled == true) {
        throw DioException(
          requestOptions: resp.requestOptions,
          type: DioExceptionType.cancel,
        );
      }
      // First byte arrived → handshake/TTFB over, start transfer timer.
      transfer ??= (Stopwatch()..start());
      received += chunk.length;
      // Throttle progress: max ~10/sec to avoid setState storm on UI thread.
      final p = (received / expected).clamp(0.0, 1.0);
      final now = DateTime.now();
      if (p - lastReport >= 0.01 ||
          now.difference(lastReportTime).inMilliseconds >= 100 ||
          p >= 1.0) {
        lastReport = p;
        lastReportTime = now;
        onProgress?.call(p);
      }
    }
    wall.stop();
    transfer?.stop();
    onProgress?.call(1.0);
    // Truncated payload (e.g. proxy cut the stream) → fail instead of
    // reporting a deflated speed.
    if (received == 0 || received < (expected * 0.5).round()) {
      throw const SpeedTestException(_interrupted);
    }
    // Prefer transfer-time (excludes handshake). Fall back to wall-clock if
    // somehow no bytes streamed.
    final elapsed = (transfer != null && received > 0)
        ? transfer.elapsed
        : wall.elapsed;
    return SpeedTestPhaseResult(
      bytes: received,
      elapsed: elapsed,
      speedMbps: mbps(received, elapsed),
    );
  }

  /// Uploads [bytes] of generated payload.
  /// Timer starts on first byte flushed (not on post() call) so TLS
  /// handshake is excluded, matching download methodology.
  /// Falls back to the public edge when the backend is stale, and retries
  /// once with a half-size payload on slow/unstable links.
  static Future<SpeedTestPhaseResult> testUpload({
    int bytes = uploadBytes,
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      return await _postUpload(
        url: uploadUrl,
        bytes: bytes,
        expectJsonReply: true,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    } on SpeedTestException {
      // Backend predates the speed routes → retry on the public edge.
    }
    try {
      return await _postUpload(
        url: edgeUploadUrl,
        bytes: bytes,
        expectJsonReply: false,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e) || !_isRetryable(e)) rethrow;
      final retryBytes = bytes ~/ 2;
      return await _postUpload(
        url: edgeUploadUrl,
        bytes: retryBytes < 256 * 1024 ? 256 * 1024 : retryBytes,
        expectJsonReply: false,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    }
  }

  static bool _isRetryable(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.unknown) {
      return true;
    }
    final code = e.response?.statusCode ?? 0;
    return e.type == DioExceptionType.badResponse && code >= 500;
  }

  static Future<SpeedTestPhaseResult> _postUpload({
    required String url,
    required int bytes,
    required bool expectJsonReply,
    void Function(double progress)? onProgress,
    CancelToken? cancelToken,
  }) async {
    // Pseudo-random but cheap payload (matches backend's incompressible body).
    // Bulk-fill with a simple LCG instead of Random().nextInt per byte
    // (2M Dart-level calls caused UI jank on low-end phones).
    final data = Uint8List(bytes);
    var s = 0xC0FFEE ^ bytes;
    for (var i = 0; i < bytes; i++) {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      data[i] = (s >> 16) & 0xff;
    }

    Stopwatch? transfer;
    var lastReport = 0.0;
    var lastReportTime = DateTime.now();
    final resp = await _dio.post(
      url,
      data: data,
      options: Options(
        contentType: 'application/octet-stream',
        responseType:
            expectJsonReply ? ResponseType.json : ResponseType.plain,
        headers: {'Content-Length': '$bytes'},
      ),
      cancelToken: cancelToken,
      onSendProgress: (sent, total) {
        transfer ??= (Stopwatch()..start());
        final denom = total > 0 ? total : bytes;
        if (denom <= 0) return;
        final p = (sent / denom).clamp(0.0, 1.0);
        final now = DateTime.now();
        if (p - lastReport >= 0.01 ||
            now.difference(lastReportTime).inMilliseconds >= 100 ||
            p >= 1.0) {
          lastReport = p;
          lastReportTime = now;
          onProgress?.call(p);
        }
      },
    );
    transfer?.stop();
    if (expectJsonReply) {
      // Guard: stale backend serves the SPA page (HTML) here → fail with a
      // clear message instead of a fake 0.
      final reply = resp.data;
      if (reply is! Map || reply['receivedBytes'] == null) {
        throw const SpeedTestException(_unavailable);
      }
    } else if (resp.statusCode != 200) {
      throw const SpeedTestException(_unavailable);
    }
    // If onSendProgress never fired (tiny payload / mocked adapter),
    // use a minimal 1ms guard via mbps() instead of zero.
    final elapsed = transfer?.elapsed ?? const Duration(milliseconds: 1);
    onProgress?.call(1.0);
    return SpeedTestPhaseResult(
      bytes: bytes,
      elapsed: elapsed,
      speedMbps: mbps(bytes, elapsed),
    );
  }
}

/// Thrown when the speed server answers with something unexpected
/// (e.g. an HTML page because the backend deployment predates the
/// `/api/speed/*` routes). Callers fall back to the public edge; the UI
/// shows this message only when every option is exhausted.
class SpeedTestException implements Exception {
  final String message;
  const SpeedTestException(this.message);

  @override
  String toString() => message;
}

class SpeedTestPhaseResult {
  final int bytes;
  final Duration elapsed;
  final double speedMbps;

  const SpeedTestPhaseResult({
    required this.bytes,
    required this.elapsed,
    required this.speedMbps,
  });

  double get megabytes => bytes / (1024 * 1024);
}
