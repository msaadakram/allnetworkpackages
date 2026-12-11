import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// In-app browser for a network's official packages page.
///
/// The company's own host (and its subdomains) navigate inside the
/// WebView; other https links open in the system browser, tel:/mailto:
/// go to the OS, and every other scheme is blocked.
class OfficialWebViewScreen extends StatefulWidget {
  const OfficialWebViewScreen({
    required this.title,
    required this.url,
    super.key,
  });

  final String title;
  final String url;

  @override
  State<OfficialWebViewScreen> createState() => _OfficialWebViewScreenState();
}

class _OfficialWebViewScreenState extends State<OfficialWebViewScreen> {
  WebViewController? _controller;
  int _progress = 100;
  bool _hasError = false;
  bool _canGoBack = false;
  bool _canGoForward = false;

  String get _initialHost => Uri.tryParse(widget.url)?.host ?? '';

  @override
  void initState() {
    super.initState();
    try {
      _createController();
    } catch (_) {
      // No WebView platform implementation on this device/test
      // environment: _controller stays null and the error state shows.
    }
  }

  void _createController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _progress = 0;
              _hasError = false;
            });
          },
          onPageFinished: (_) async {
            if (!mounted) return;
            setState(() => _progress = 100);
            await _refreshNavState();
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            // Only main-frame failures blank the page; sub-resource
            // failures (trackers/ads) must not.
            if (error.isForMainFrame != false) {
              setState(() => _hasError = true);
            }
          },
          onHttpError: (_) {
            if (!mounted) return;
            setState(() => _hasError = true);
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            final scheme = uri.scheme.toLowerCase();
            if (scheme == 'https') {
              final host = uri.host.toLowerCase();
              final homeHost = _initialHost.toLowerCase();
              if (host == homeHost || host.endsWith('.$homeHost')) {
                return NavigationDecision.navigate;
              }
              unawaited(_openExternally(request.url));
              return NavigationDecision.prevent;
            }
            if (scheme == 'tel' || scheme == 'mailto') {
              unawaited(_openExternally(request.url));
            }
            return NavigationDecision.prevent;
          },
        ),
      );
    unawaited(_loadInitial());
  }

  Future<void> _loadInitial() async {
    final controller = _controller;
    if (controller == null) return;
    if (mounted) setState(() => _progress = 0);
    try {
      await controller.loadRequest(Uri.parse(widget.url));
    } catch (_) {
      if (!mounted) return;
      setState(() => _hasError = true);
    }
  }

  Future<void> _refreshNavState() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      final back = await controller.canGoBack();
      final forward = await controller.canGoForward();
      if (!mounted) return;
      setState(() {
        _canGoBack = back;
        _canGoForward = forward;
      });
    } catch (_) {
      // Navigation buttons simply stay disabled.
    }
  }

  Future<void> _reload() async {
    setState(() {
      _hasError = false;
      _progress = 0;
    });
    try {
      await _controller?.reload();
    } catch (_) {
      await _loadInitial();
    }
  }

  Future<void> _openExternally(String url) async {
    final uri = Uri.tryParse(url) ?? Uri.parse(widget.url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openInBrowser() async {
    try {
      await AppActions.openUrl(widget.url);
    } catch (_) {
      if (!mounted) return;
      showToolMessage(context, 'No browser app was found.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: widget.title,
      subtitle: _initialHost.isEmpty ? widget.url : _initialHost,
      actions: [
        PremiumIconButton(
          icon: Icons.open_in_browser_rounded,
          tooltip: 'Open in browser',
          onPressed: () => unawaited(_openInBrowser()),
        ),
      ],
      bottomBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: NeumorphicSurface(
            radius: 23,
            depth: 5,
            color: AppColors.surfaceBright,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                PremiumIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: _canGoBack ? () => _controller?.goBack() : null,
                ),
                PremiumIconButton(
                  icon: Icons.arrow_forward_rounded,
                  tooltip: 'Forward',
                  onPressed: _canGoForward
                      ? () => _controller?.goForward()
                      : null,
                ),
                PremiumIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Reload',
                  onPressed: () => unawaited(_reload()),
                ),
                PremiumIconButton(
                  icon: Icons.public_rounded,
                  tooltip: 'Open in browser',
                  onPressed: () => unawaited(_openInBrowser()),
                ),
              ],
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              if (_controller != null) WebViewWidget(controller: _controller!),
              if (_progress < 100)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(
                    value: _progress == 0 ? null : _progress / 100,
                    color: AppColors.primary,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              if (_hasError || _controller == null)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.surfaceBright,
                    child: ToolMessageState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not load page',
                      message:
                          'Could not load ${widget.url}. '
                          'Check your internet connection and try again, '
                          'or open the page in your browser.',
                      actionLabel: 'Reload',
                      onAction: () => unawaited(_reload()),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
