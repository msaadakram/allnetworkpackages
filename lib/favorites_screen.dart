import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'models.dart';
import 'package_detail_screen.dart';
import 'package_repository.dart';
import 'premium_ui.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({
    required this.network,
    required this.repository,
    super.key,
  });

  final MobileNetwork network;
  final PackageRepository repository;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  late Future<List<NetworkPackage>> _favoritesFuture;

  @override
  void initState() {
    super.initState();
    _favoritesFuture = widget.repository.getFavorites(
      widget.network.packageNetworkId,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.background,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: PremiumBackdrop(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 13, 18, 8),
                      child: PremiumTopBar(
                        title: '${widget.network.flowTitle} Favorite Offers',
                        subtitle: 'Your saved packages',
                        leading: PremiumIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        actions: [
                          PremiumIconButton(
                            icon: Icons.delete_outline_rounded,
                            tooltip: 'Clear favorites',
                            onPressed: _confirmClearFavorites,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: FutureBuilder<List<NetworkPackage>>(
                        future: _favoritesFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const _FavoritesLoadingState();
                          }
                          if (snapshot.hasError) {
                            return _FavoritesMessageState(
                              icon: Icons.cloud_off_rounded,
                              title: 'Could not load favorites',
                              message: '${snapshot.error}',
                              actionLabel: 'Retry',
                              onAction: _retryFavorites,
                            );
                          }

                          final favorites =
                              snapshot.data ?? const <NetworkPackage>[];
                          if (favorites.isEmpty) {
                            return const _FavoritesMessageState(
                              icon: Icons.favorite_rounded,
                              title: 'No favorite packages yet',
                              message: 'Open a package and use “Add to favorites” to keep it close.',
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.only(top: 7, bottom: 26),
                            itemCount: favorites.length,
                            itemBuilder: (context, index) {
                              final package = favorites[index];
                              return PackageCard(
                                network: widget.network,
                                package: package,
                                onTap: () => _openPackage(package),
                                onSubscribe: () => _activate(package),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClearFavorites() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
        title: const Text('Clear favorites?'),
        content: SingleChildScrollView(
          child: Text(
            'This removes all saved ${widget.network.name} packages. '
            'This action cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear favorites'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _clearFavorites();
  }

  Future<void> _clearFavorites() async {
    try {
      await widget.repository.clearFavorites(widget.network.packageNetworkId);
      if (!mounted) return;
      setState(() {
        _favoritesFuture = widget.repository.getFavorites(
          widget.network.packageNetworkId,
        );
      });
    } catch (_) {
      if (!mounted) return;
      _showMessage('Favorites could not be cleared.');
    }
  }

  void _retryFavorites() {
    setState(() {
      _favoritesFuture = widget.repository.getFavorites(
        widget.network.packageNetworkId,
      );
    });
  }

  void _openPackage(NetworkPackage package) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PackageDetailScreen(
          package: package,
          network: widget.network,
          repository: widget.repository,
        ),
      ),
    );
  }

  Future<void> _activate(NetworkPackage package) async {
    final sendCode = package.sendCode;
    final activateCode = package.activateCode;
    try {
      if (sendCode != null) {
        await AppActions.sendSms(activateCode ?? '', sendCode);
      } else if (activateCode != null && activateCode.isNotEmpty) {
        await AppActions.dial(activateCode);
      } else {
        if (!mounted) return;
        _showMessage('Activation code is not given');
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage('No compatible app was found.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _FavoritesLoadingState extends StatelessWidget {
  const _FavoritesLoadingState();

  @override
  Widget build(BuildContext context) {
    return const CustomScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
        ),
      ],
    );
  }
}

class _FavoritesMessageState extends StatelessWidget {
  const _FavoritesMessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    NeumorphicInset(
                      radius: 34,
                      depth: 6,
                      padding: const EdgeInsets.all(20),
                      child: Icon(icon, color: AppColors.primary, size: 36),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    if (actionLabel != null && onAction != null) ...[
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: onAction,
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(actionLabel!),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
