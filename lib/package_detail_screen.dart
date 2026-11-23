import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'models.dart';
import 'package_repository.dart';
import 'premium_ui.dart';

class PackageDetailScreen extends StatefulWidget {
  const PackageDetailScreen({
    required this.package,
    required this.network,
    required this.repository,
    super.key,
  });

  final NetworkPackage package;
  final MobileNetwork network;
  final PackageRepository repository;

  @override
  State<PackageDetailScreen> createState() => _PackageDetailScreenState();
}

class _PackageDetailScreenState extends State<PackageDetailScreen> {
  bool _isFavorite = false;
  bool _favoriteLoaded = false;

  NetworkPackage get package => widget.package;
  MobileNetwork get network => widget.network;
  PackageRepository get repository => widget.repository;

  @override
  void initState() {
    super.initState();
    _loadFavoriteState();
  }

  Future<void> _loadFavoriteState() async {
    try {
      final isFavorite = await repository.isFavorite(package);
      if (!mounted) return;
      setState(() {
        _isFavorite = isFavorite;
        _favoriteLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _favoriteLoaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _detailRows();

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
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 13, 18, 8),
                      child: PremiumTopBar(
                        title: 'Package details',
                        subtitle: network.name,
                        leading: PremiumIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        actions: [
                          PremiumIconButton(
                            icon: Icons.favorite_rounded,
                            tooltip: _isFavorite
                                ? 'Saved to favorites'
                                : 'Add to favorites',
                            selected: _isFavorite,
                            onPressed: !_favoriteLoaded || _isFavorite
                                ? null
                                : () => _addFavorite(context),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 26),
                        children: [
                          _PackageHero(package: package, network: network),
                          const SizedBox(height: 22),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: PremiumSectionTitle(
                              title: 'Offer breakdown',
                              subtitle: 'Everything included in this package',
                            ),
                          ),
                          const SizedBox(height: 11),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final cardWidth = (constraints.maxWidth - 12) / 2;
                              return Wrap(
                                spacing: 0,
                                runSpacing: 0,
                                children: [
                                  for (final row in rows)
                                    SizedBox(
                                      width: cardWidth,
                                      child: DetailCard(
                                        label: row.$1,
                                        value: row.$2,
                                        network: network,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 17),
                          NeumorphicSurface(
                            radius: 23,
                            depth: 5,
                            color: AppColors.surfaceBright,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(
                                          alpha: 0.1,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.notes_rounded,
                                        color: AppColors.primary,
                                        size: 18,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      'Package details',
                                      style: TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  package.detailText.isEmpty
                                      ? 'No additional information is available for this package.'
                                      : package.detailText,
                                  style: const TextStyle(
                                    color: AppColors.textMuted,
                                    fontSize: 12,
                                    height: 1.55,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: _DetailActionBar(
          onShare: () => _share(context),
          onActivate: () => _showActivationDialog(context),
          onFavorite: !_favoriteLoaded || _isFavorite
              ? null
              : () => _addFavorite(context),
          isFavorite: _isFavorite,
        ),
      ),
    );
  }

  List<(String, String)> _detailRows() {
    return [
      ('On-net', package.onNet == null ? '--' : '${package.onNet} mins'),
      ('Off-net', package.offNet == null ? '--' : '${package.offNet} mins'),
      ('SMS', package.sms == null ? '--' : '${package.sms} messages'),
      ('Internet', package.dataDisplay),
      ('Validity', package.validityDisplay),
      ('Price', package.price == null ? '--' : 'Rs. ${package.price}'),
      ('Activate', package.activateCode ?? '--'),
      ('De-activate', package.deactivateCode ?? '--'),
    ];
  }

  Future<void> _showActivationDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm activation'),
        content: SingleChildScrollView(
          child: Text(
            'Would you like to subscribe to this package?\n\n${package.name}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('yes'),
            child: const Text('Yes, activate'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (result == 'yes' && context.mounted) {
      await _activate(context);
    }
  }

  Future<void> _activate(BuildContext context) async {
    final sendCode = package.sendCode;
    final activateCode = package.activateCode;
    try {
      if (sendCode != null) {
        await AppActions.sendSms(activateCode ?? '', sendCode);
      } else if (activateCode != null && activateCode.isNotEmpty) {
        await AppActions.dial(activateCode);
      } else {
        if (!context.mounted) return;
        _showMessage(context, 'Activation code is not given');
      }
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'No compatible app was found.');
    }
  }

  Future<void> _addFavorite(BuildContext context) async {
    try {
      final added = await repository.addFavorite(package);
      if (!context.mounted) return;
      setState(() => _isFavorite = true);
      _showMessage(
        context,
        added
            ? 'Offer is added to favorites.'
            : 'Offer already exists in favorites.',
      );
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'Offer could not be added to favorites.');
    }
  }

  Future<void> _share(BuildContext context) async {
    final activation = package.sendCode == null
        ? 'Dial ${package.activateCode ?? ''}'
        : 'Send ${package.sendCode} To ${package.activateCode ?? ''}';
    final details = package.detail == null || package.detail!.isEmpty
        ? ''
        : package.detail!;
    final text =
        'Network:  ${network.shareTitle}\n\n'
        'Offer Name:\n${package.name}\n\n'
        'To Activate:\n$activation\n\n'
        'Volume:\n${package.volumeSummary}\n\n'
        'Validity:\n${package.validity ?? ''}\n\n'
        'Price:\n${package.price ?? ''}\n\n'
        'Details:\n$details\n\n\n'
        'Download App From PlayStore:\n'
        'https://play.google.com/store/apps/details?id=com.studio.pak.allsimpackages2026';

    try {
      await AppActions.share('All Network Packages', text);
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'No compatible app was found.');
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _PackageHero extends StatelessWidget {
  const _PackageHero({required this.package, required this.network});

  final NetworkPackage package;
  final MobileNetwork network;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 25,
      depth: 6,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NetworkLogo(asset: network.cardAsset, size: 68, padding: 11),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      package.name,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${network.name} network offer',
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Expanded(
                child: _HeroMetric(
                  icon: Icons.schedule_rounded,
                  label: 'VALIDITY',
                  value: package.validityDisplay,
                  color: AppColors.validityRed,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: _HeroMetric(
                  icon: Icons.payments_rounded,
                  label: 'PRICE',
                  value: package.price == null ? '--' : 'Rs. ${package.price}',
                  color: AppColors.packageGreen,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return NeumorphicInset(
      radius: 18,
      depth: 4,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailActionBar extends StatelessWidget {
  const _DetailActionBar({
    required this.onShare,
    required this.onActivate,
    required this.onFavorite,
    required this.isFavorite,
  });

  final VoidCallback onShare;
  final VoidCallback onActivate;
  final VoidCallback? onFavorite;
  final bool isFavorite;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF0F6FF), AppColors.background],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          child: NeumorphicSurface(
            radius: 23,
            depth: 5,
            color: AppColors.surfaceBright,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final useCompactLayout =
                    constraints.maxWidth < 340 || textScale > 1.3;

                if (useCompactLayout) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GradientActionButton(
                        label: 'Activate',
                        icon: Icons.bolt_rounded,
                        height: 52,
                        compact: true,
                        onPressed: onActivate,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PremiumIconButton(
                            icon: Icons.share_rounded,
                            tooltip: 'Share package',
                            onPressed: onShare,
                          ),
                          const SizedBox(width: 24),
                          PremiumIconButton(
                            icon: Icons.favorite_rounded,
                            tooltip: isFavorite
                                ? 'Saved to favorites'
                                : 'Add to favorites',
                            selected: isFavorite,
                            onPressed: onFavorite,
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    PremiumIconButton(
                      icon: Icons.share_rounded,
                      tooltip: 'Share package',
                      onPressed: onShare,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: GradientActionButton(
                        label: 'Activate',
                        icon: Icons.bolt_rounded,
                        height: 48,
                        compact: true,
                        onPressed: onActivate,
                      ),
                    ),
                    const SizedBox(width: 11),
                    PremiumIconButton(
                      icon: Icons.favorite_rounded,
                      tooltip: isFavorite
                          ? 'Saved to favorites'
                          : 'Add to favorites',
                      selected: isFavorite,
                      onPressed: onFavorite,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
