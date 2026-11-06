import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'models.dart';
import 'package_detail_screen.dart';
import 'package_repository.dart';
import 'premium_ui.dart';

class PackageScreen extends StatefulWidget {
  const PackageScreen({
    required this.network,
    required this.category,
    required this.repository,
    super.key,
  });

  final MobileNetwork network;
  final OfferCategory category;
  final PackageRepository repository;

  @override
  State<PackageScreen> createState() => _PackageScreenState();
}

class _PackageScreenState extends State<PackageScreen> {
  late Future<List<NetworkPackage>> _packagesFuture;
  final _searchController = TextEditingController();
  String _query = '';
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _packagesFuture = widget.repository.getPackages(
      networkId: widget.network.packageNetworkId,
      offerId: widget.category.id,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
                        title:
                            '${widget.network.flowTitle} ${widget.category.name}',
                        subtitle: '${widget.network.name} offers',
                        leading: PremiumIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        actions: [
                          PremiumIconButton(
                            icon: _searchOpen ? Icons.close : Icons.search,
                            tooltip: _searchOpen ? 'Close search' : 'Search',
                            onPressed: _toggleSearch,
                          ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _searchOpen
                          ? Padding(
                              key: const ValueKey('search'),
                              padding: const EdgeInsets.fromLTRB(18, 7, 18, 10),
                              child: PremiumTextField(
                                controller: _searchController,
                                autofocus: true,
                                hintText: 'Search package or activation code',
                                prefixIcon: Icons.search_rounded,
                                textInputAction: TextInputAction.search,
                                onChanged: (value) =>
                                    setState(() => _query = value),
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey('closed')),
                    ),
                    Expanded(
                      child: FutureBuilder<List<NetworkPackage>>(
                        future: _packagesFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const _PackageLoadingState();
                          }
                          if (snapshot.hasError) {
                            return _PackageEmptyState(
                              icon: Icons.cloud_off_rounded,
                              title: 'Could not load packages',
                              subtitle: '${snapshot.error}',
                              actionLabel: 'Retry',
                              actionIcon: Icons.refresh_rounded,
                              onAction: _retryPackages,
                            );
                          }

                          final packages =
                              snapshot.data ?? const <NetworkPackage>[];
                          final filtered = _query.isEmpty
                              ? packages
                              : packages
                                    .where(
                                      (package) => package.matchesQuery(_query),
                                    )
                                    .toList(growable: false);
                          if (filtered.isEmpty) {
                            return _PackageEmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'No matching packages',
                              subtitle: _query.isEmpty
                                  ? 'There are no offers in this category yet.'
                                  : 'Try a different package name or activation code.',
                              actionLabel: _query.isEmpty
                                  ? null
                                  : 'Clear search',
                              actionIcon: Icons.close_rounded,
                              onAction: _query.isEmpty ? null : _clearSearch,
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.only(top: 7, bottom: 26),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final package = filtered[index];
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

  void _toggleSearch() {
    setState(() {
      _searchOpen = !_searchOpen;
      if (!_searchOpen) {
        _query = '';
        _searchController.clear();
      }
    });
  }

  void _clearSearch() {
    setState(() {
      _query = '';
      _searchController.clear();
    });
  }

  void _retryPackages() {
    setState(() {
      _packagesFuture = widget.repository.getPackages(
        networkId: widget.network.packageNetworkId,
        offerId: widget.category.id,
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

class _PackageLoadingState extends StatelessWidget {
  const _PackageLoadingState();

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

class _PackageEmptyState extends StatelessWidget {
  const _PackageEmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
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
                      radius: 32,
                      depth: 6,
                      padding: const EdgeInsets.all(19),
                      child: Icon(icon, color: AppColors.primary, size: 34),
                    ),
                    const SizedBox(height: 17),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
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
                        icon: Icon(actionIcon),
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
