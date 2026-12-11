import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'app_widgets.dart';
import 'favorites_screen.dart';
import 'models.dart';
import 'official_webview_screen.dart';
import 'package_repository.dart';
import 'package_screen.dart';
import 'premium_ui.dart';

class NetworkScreen extends StatelessWidget {
  const NetworkScreen({
    required this.network,
    required this.repository,
    super.key,
  });

  final MobileNetwork network;
  final PackageRepository repository;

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
        drawer: Drawer(child: _NetworkDrawer(network: network)),
        body: Builder(
          builder: (scaffoldContext) => PremiumBackdrop(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 13, 18, 10),
                        sliver: SliverToBoxAdapter(
                          child: PremiumTopBar(
                            title: '${network.flowTitle} Offers',
                            subtitle: 'Packages, minutes, SMS and internet',
                            leading: PremiumIconButton(
                              icon: Icons.menu_rounded,
                              tooltip: 'Open menu',
                              onPressed: () =>
                                  Scaffold.of(scaffoldContext).openDrawer(),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        sliver: SliverToBoxAdapter(
                          child: NeumorphicSurface(
                            radius: 26,
                            depth: 6,
                            color: AppColors.surfaceBright,
                            padding: const EdgeInsets.all(7),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: AspectRatio(
                                aspectRatio: 12 / 4.4,
                                child: Image.asset(
                                  network.headerAsset,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      ColoredBox(color: network.primaryColor),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        sliver: SliverToBoxAdapter(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final twoColumns =
                                  constraints.maxWidth < 380 ||
                                  MediaQuery.textScalerOf(context).scale(1) >
                                      1.3;
                              final columns = twoColumns ? 2 : 4;
                              final gap = twoColumns ? 9.0 : 8.0;
                              final itemWidth =
                                  (constraints.maxWidth - gap * (columns - 1)) /
                                  columns;
                              final actions = [
                                (
                                  Icons.account_balance_wallet_rounded,
                                  'Balance',
                                  () => _dial(context, network.serviceCodes[0]),
                                ),
                                (
                                  Icons.sms_rounded,
                                  'SMS',
                                  () => _checkSms(
                                    context,
                                    network.serviceCodes[1],
                                  ),
                                ),
                                (
                                  Icons.timer_rounded,
                                  'Minutes',
                                  () => _dial(context, network.serviceCodes[2]),
                                ),
                                (
                                  Icons.wifi_rounded,
                                  'Internet',
                                  () => _dial(context, network.serviceCodes[3]),
                                ),
                              ];

                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: [
                                  for (final action in actions)
                                    SizedBox(
                                      width: itemWidth,
                                      child: _QuickAction(
                                        icon: action.$1,
                                        label: action.$2,
                                        onTap: action.$3,
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                      if (network.officialPackagesUrl.isNotEmpty) ...[
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          sliver: SliverToBoxAdapter(
                            child: _OfficialPageButton(network: network),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        sliver: SliverToBoxAdapter(
                          child: PremiumSectionTitle(
                            title: 'Offer categories',
                            subtitle:
                                'Select a category to see available packages',
                            trailing: PremiumBadge(
                              label: network.name.toUpperCase(),
                              color: network.primaryDarkColor,
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 13)),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                        sliver: SliverToBoxAdapter(
                          child: FutureBuilder<List<OfferCategory>>(
                            future: repository.getCategories(
                              network.packageNetworkId,
                            ),
                            builder: (context, snapshot) {
                              final categories =
                                  snapshot.data ??
                                  OfferCategory.forNetwork(
                                    network.packageNetworkId,
                                  );
                              return LayoutBuilder(
                                builder: (context, constraints) {
                                  final columns = constraints.maxWidth >= 720
                                      ? 3
                                      : constraints.maxWidth >= 400
                                      ? 2
                                      : 1;
                                  return GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: columns,
                                          crossAxisSpacing: 12,
                                          mainAxisSpacing: 12,
                                          mainAxisExtent:
                                              94 +
                                              (MediaQuery.textScalerOf(context)
                                                          .scale(1) -
                                                      1) *
                                                  50,
                                        ),
                                    itemCount: categories.length,
                                    itemBuilder: (context, index) {
                                      final category = categories[index];
                                      return CategoryCard(
                                        category: category,
                                        network: network,
                                        onTap: () =>
                                            _openCategory(context, category),
                                      );
                                    },
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _dial(BuildContext context, String code) async {
    try {
      await AppActions.dial(code);
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'No compatible app was found.');
    }
  }

  Future<void> _checkSms(BuildContext context, String code) async {
    if (network.packageNetworkId == 2) {
      try {
        await AppActions.sendSms(code, ' ');
      } catch (_) {
        if (!context.mounted) return;
        _showMessage(context, 'No compatible app was found.');
        return;
      }
      if (!context.mounted) return;
      _showMessage(context, 'Send an empty message to: $code');
      return;
    }
    await _dial(context, code);
  }

  void _openCategory(BuildContext context, OfferCategory category) {
    switch (category.kind) {
      case OfferCategoryKind.package:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PackageScreen(
              network: network,
              category: category,
              repository: repository,
            ),
          ),
        );
      case OfferCategoryKind.favorite:
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                FavoritesScreen(network: network, repository: repository),
          ),
        );
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Opens the network's official packages page in the in-app WebView.
void openOfficialPackagesPage(BuildContext context, MobileNetwork network) {
  if (network.officialPackagesUrl.isEmpty) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => OfficialWebViewScreen(
        title: '${network.name} Official Packages',
        url: network.officialPackagesUrl,
      ),
    ),
  );
}

class _OfficialPageButton extends StatelessWidget {
  const _OfficialPageButton({required this.network});

  final MobileNetwork network;

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(network.officialPackagesUrl)?.host ?? '';
    return Semantics(
      button: true,
      label: 'View packages on the official ${network.name} website',
      child: NeumorphicSurface(
        radius: 20,
        depth: 5,
        color: AppColors.surfaceBright,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        onTap: () => openOfficialPackagesPage(context, network),
        child: Row(
          children: [
            NeumorphicInset(
              radius: 14,
              depth: 4,
              padding: const EdgeInsets.all(10),
              child: Icon(
                Icons.language_rounded,
                color: network.primaryDarkColor,
                size: 22,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Official Packages Page',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    host.isEmpty
                        ? 'Opens in the app browser'
                        : '$host — opens in the app',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: network.primaryColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 18,
      depth: 4,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 11),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primary, size: 21),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _NetworkDrawer extends StatelessWidget {
  const _NetworkDrawer({required this.network});

  final MobileNetwork network;

  @override
  Widget build(BuildContext context) {
    final codes = network.serviceCodes;
    return PremiumBackdrop(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
              child: NeumorphicSurface(
                radius: 26,
                depth: 8,
                color: AppColors.surfaceBright,
                padding: const EdgeInsets.all(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: AspectRatio(
                    aspectRatio: 2,
                    child: Image.asset(
                      network.bannerAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          ColoredBox(color: network.primaryColor),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  _drawerItem(
                    context,
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'Check remaining balance',
                    onTap: () =>
                        _select(context, () => AppActions.dial(codes[0])),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.sms_rounded,
                    title: 'Check remaining SMS',
                    onTap: () =>
                        _select(context, () => _checkSms(context, codes[1])),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.timer_rounded,
                    title: 'Check remaining minutes',
                    onTap: () =>
                        _select(context, () => AppActions.dial(codes[2])),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.wifi_rounded,
                    title: 'Check remaining internet',
                    onTap: () =>
                        _select(context, () => AppActions.dial(codes[3])),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.card_giftcard_rounded,
                    title: 'Card recharge',
                    onTap: () =>
                        _select(context, () => _showCardDialog(context)),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.account_balance_rounded,
                    title: 'Get advance loan',
                    onTap: () =>
                        _select(context, () => _getAdvance(context, codes[5])),
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.swap_horiz_rounded,
                    title: 'Balance share',
                    onTap: () => _select(context, () => _shareBalance(context)),
                  ),
                  if (network.officialPackagesUrl.isNotEmpty)
                    _drawerItem(
                      context,
                      icon: Icons.language_rounded,
                      title: 'Official packages page',
                      onTap: () => _select(
                        context,
                        () => openOfficialPackagesPage(context, network),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NeumorphicSurface(
        radius: 19,
        depth: 5,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  void _select(BuildContext context, VoidCallback action) {
    Scaffold.of(context).closeDrawer();
    Future.microtask(action);
  }

  Future<void> _checkSms(BuildContext context, String code) async {
    if (network.packageNetworkId == 2) {
      try {
        await AppActions.sendSms(code, ' ');
      } catch (_) {
        if (!context.mounted) return;
        _showMessage(context, 'No compatible app was found.');
        return;
      }
      if (!context.mounted) return;
      _showMessage(context, 'Send Empty Message to: $code');
      return;
    }
    try {
      await AppActions.dial(code);
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'No compatible app was found.');
    }
  }

  Future<void> _getAdvance(BuildContext context, String code) async {
    try {
      await AppActions.dial(code);
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(context, 'No compatible app was found.');
      return;
    }
    if (!context.mounted) return;
    _showMessage(context, 'Tax + Service Charges may apply');
  }

  void _showCardDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _CardDialog(network: network),
    );
  }

  void _shareBalance(BuildContext context) {
    if (network.packageNetworkId == 4) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('${network.flowTitle} Balance Share'),
          content: const Text(
            'Procedure!\n\n1)   Dial *828#\n'
            '2)   Enter Recipient Mobile No.\n'
            '3)   Enter Amount to be shared\n'
            '4)   Reply with 1 to confirm',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Ok'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (_) => _BalanceShareDialog(network: network),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CardDialog extends StatefulWidget {
  const _CardDialog({required this.network});

  final MobileNetwork network;

  @override
  State<_CardDialog> createState() => _CardDialogState();
}

class _CardDialogState extends State<_CardDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.network.flowTitle} Card Recharge'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter Card Number (14 Digits):'),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              maxLength: 14,
              decoration: const InputDecoration(
                hintText: 'xxxxxxxxxxxxxx',
                counterText: '',
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, value, _) =>
                  Text('${value.text.length}/14', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _proceed, child: const Text('Proceed')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _proceed() async {
    final value = _controller.text;
    if (value.isEmpty) {
      _toast('Please Enter 14 Digit Card Number');
      return;
    }
    if (value.length < 14) {
      _toast('Card Number is less than 14 Digits');
      return;
    }

    try {
      await AppActions.dial('${widget.network.serviceCodes[4]}$value#');
    } catch (_) {
      _toast('No compatible app was found.');
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _BalanceShareDialog extends StatefulWidget {
  const _BalanceShareDialog({required this.network});

  final MobileNetwork network;

  @override
  State<_BalanceShareDialog> createState() => _BalanceShareDialogState();
}

class _BalanceShareDialogState extends State<_BalanceShareDialog> {
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUfone = widget.network.packageNetworkId == 2;
    final recipientLength = isUfone ? 11 : 12;
    final recipientHint = switch (widget.network.packageNetworkId) {
      1 => '92300xxxxxxx',
      2 => '0333xxxxxxx',
      3 => '92345xxxxxxx',
      _ => '',
    };
    final amountHint = switch (widget.network.packageNetworkId) {
      1 => 'Amount Rs. (15 - 500)',
      2 => 'Amount Rs. (10 - 200)',
      3 => 'Amount Rs. (15 - 200)',
      _ => '',
    };

    return AlertDialog(
      title: Text('${widget.network.flowTitle} Balance Share'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter Recipient Mobile No:'),
            TextField(
              controller: _recipientController,
              keyboardType: TextInputType.number,
              maxLength: recipientLength,
              decoration: InputDecoration(
                hintText: recipientHint,
                counterText: '',
              ),
            ),
            ValueListenableBuilder(
              valueListenable: _recipientController,
              builder: (context, value, _) => Text(
                '${value.text.length}/$recipientLength',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            const Text('Enter Amount:'),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              maxLength: 3,
              decoration: InputDecoration(
                hintText: amountHint,
                counterText: '',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _proceed, child: const Text('Proceed')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _proceed() async {
    final recipient = _recipientController.text;
    final amount = _amountController.text;
    final isUfone = widget.network.packageNetworkId == 2;
    final recipientLength = isUfone ? 11 : 12;

    if (recipient.isEmpty && amount.isEmpty) {
      _toast('Please Enter Valid Number and Amount');
      return;
    }
    if (recipient.isEmpty || recipient.length < recipientLength) {
      _toast('Please Enter Valid Recipient Number');
      return;
    }
    if (amount.isEmpty) {
      _toast('Please Enter Amount to be shared');
      return;
    }
    if (recipient.length != recipientLength || amount.isEmpty) {
      _toast('Please Enter Valid Number and Amount');
      return;
    }

    try {
      if (isUfone) {
        await AppActions.sendSms(
          widget.network.serviceCodes[7],
          '${recipient}U2U$amount',
        );
      } else {
        await AppActions.dial(
          '${widget.network.serviceCodes[7]}$recipient*$amount#',
        );
      }
    } catch (_) {
      _toast('No compatible app was found.');
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
