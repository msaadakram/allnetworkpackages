import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// Loads `https://cnic.sims.pk/` in-app with reload, back/forward and
/// "open in browser" controls (same portal as the SIM Owner app).
class CnicWebViewScreen extends StatefulWidget {
  const CnicWebViewScreen({super.key});

  static const String portalUrl = 'https://cnic.sims.pk/';

  @override
  State<CnicWebViewScreen> createState() => _CnicWebViewScreenState();
}

class _CnicWebViewScreenState extends State<CnicWebViewScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _hasError = false;
  bool _canGoBack = false;
  bool _canGoForward = false;

  @override
  void initState() {
    super.initState();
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
            if (error.isForMainFrame != false) {
              setState(() => _hasError = true);
            }
          },
          onHttpError: (_) {
            if (!mounted) return;
            setState(() => _hasError = true);
          },
          onNavigationRequest: (request) {
            // Keep the portal inside the WebView; external links and
            // tel:/mailto: go to the OS, everything else is blocked.
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            final scheme = uri.scheme.toLowerCase();
            if (scheme == 'https') {
              final portalHost =
                  Uri.tryParse(CnicWebViewScreen.portalUrl)?.host ?? '';
              final host = uri.host.toLowerCase();
              if (host == portalHost || host.endsWith('.$portalHost')) {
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
      )
      ..loadRequest(Uri.parse(CnicWebViewScreen.portalUrl));
  }

  Future<void> _refreshNavState() async {
    try {
      final back = await _controller.canGoBack();
      final forward = await _controller.canGoForward();
      if (!mounted) return;
      setState(() {
        _canGoBack = back;
        _canGoForward = forward;
      });
    } catch (_) {
      // Nav buttons simply stay disabled.
    }
  }

  Future<void> _reload() async {
    setState(() {
      _hasError = false;
      _progress = 0;
    });
    try {
      await _controller.reload();
    } catch (_) {
      await _controller.loadRequest(Uri.parse(CnicWebViewScreen.portalUrl));
    }
  }

  Future<void> _openExternally(String url) async {
    final uri = Uri.tryParse(url) ?? Uri.parse(CnicWebViewScreen.portalUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'CNIC Web Portal',
      subtitle: 'cnic.sims.pk',
      actions: [
        PremiumIconButton(
          icon: Icons.open_in_browser_rounded,
          tooltip: 'Open in browser',
          onPressed: () => _openExternally(CnicWebViewScreen.portalUrl),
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
                  onPressed: _canGoBack
                      ? () => _controller.goBack()
                      : null,
                ),
                PremiumIconButton(
                  icon: Icons.arrow_forward_rounded,
                  tooltip: 'Forward',
                  onPressed: _canGoForward
                      ? () => _controller.goForward()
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
                  onPressed: () async {
                    try {
                      await AppActions.openUrl(
                        CnicWebViewScreen.portalUrl,
                      );
                    } catch (_) {
                      if (!context.mounted) return;
                      showToolMessage(
                        context,
                        'No browser app was found.',
                      );
                    }
                  },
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
              WebViewWidget(controller: _controller),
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
              if (_hasError)
                Positioned.fill(
                  child: ColoredBox(
                    color: AppColors.surfaceBright,
                    child: ToolMessageState(
                      icon: Icons.cloud_off_rounded,
                      title: 'Could not load portal',
                      message:
                          'Could not load ${CnicWebViewScreen.portalUrl}. '
                          'Check your internet connection and try again.',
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
