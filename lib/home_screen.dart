import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_actions.dart';
import 'app_theme.dart';
import 'models.dart';
import 'network_screen.dart';
import 'package_repository.dart';
import 'premium_ui.dart';

/// A storefront-style home screen for network packages.
///
/// The layout follows the supplied green commerce reference while preserving
/// the package-search and network-navigation flow of the production app.
class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.repository, super.key});

  final PackageRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _finderKey = GlobalKey();
  final _browseKey = GlobalKey();

  String _query = '';
  String _usage = 'Everyday';
  String _priority = 'Data';
  String _frequency = 'Monthly';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MobileNetwork> get _filteredNetworks {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return MobileNetwork.all;
    return MobileNetwork.all
        .where((network) => network.name.toLowerCase().contains(query))
        .toList(growable: false);
  }

  List<MobileNetwork> get _recommendedNetworks {
    final seed = '$_usage$_priority$_frequency'.codeUnits.fold<int>(
      0,
      (value, unit) => value + unit,
    );
    final result = <MobileNetwork>[];
    for (var index = 0; index < 3; index++) {
      result.add(
        MobileNetwork.all[(seed + index * 2) % MobileNetwork.all.length],
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final networks = _filteredNetworks;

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
        drawer: const Drawer(child: _MainDrawer()),
        body: Builder(
          builder: (scaffoldContext) => PremiumBackdrop(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                        child: _PromoStrip(
                          onMenu: () =>
                              Scaffold.of(scaffoldContext).openDrawer(),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _QuickNetworkStrip(onNetworkTap: _openNetwork),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                          child: _HeroSection(
                            finderKey: _finderKey,
                            browseKey: _browseKey,
                            onFindPackage: () => _scrollTo(_finderKey),
                            onBrowse: () => _scrollTo(_browseKey),
                            onNetworkTap: _openNetwork,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: _ValueMarquee()),
                      SliverToBoxAdapter(
                        child: _FinderSection(
                          key: _finderKey,
                          usage: _usage,
                          priority: _priority,
                          frequency: _frequency,
                          recommendations: _recommendedNetworks,
                          onUsageChanged: (value) =>
                              setState(() => _usage = value),
                          onPriorityChanged: (value) =>
                              setState(() => _priority = value),
                          onFrequencyChanged: (value) =>
                              setState(() => _frequency = value),
                          onNetworkTap: _openNetwork,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _PackageSection(
                          key: _browseKey,
                          networks: networks,
                          controller: _searchController,
                          query: _query,
                          onChanged: (value) => setState(() => _query = value),
                          onClear: _clearSearch,
                          onNetworkTap: _openNetwork,
                        ),
                      ),
                      const SliverToBoxAdapter(child: _HomeFeatureCard()),
                      const SliverToBoxAdapter(child: _Footer()),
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

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  void _scrollTo(GlobalKey key) {
    final context = key.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      alignment: 0.02,
    );
  }

  void _openNetwork(MobileNetwork network) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            NetworkScreen(network: network, repository: widget.repository),
      ),
    );
  }
}

class _PromoStrip extends StatelessWidget {
  const _PromoStrip({required this.onMenu});

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      padding: const EdgeInsets.fromLTRB(16, 9, 12, 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'FRESH OFFERS  •  BEST PACKAGES FROM EVERY NETWORK',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: 'Open menu',
            onTap: onMenu,
            excludeSemantics: true,
            child: Tooltip(
              message: 'Open menu',
              child: InkWell(
                onTap: onMenu,
                borderRadius: BorderRadius.circular(99),
                child: const Padding(
                  padding: EdgeInsets.all(7),
                  child: Icon(
                    Icons.menu_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.finderKey,
    required this.browseKey,
    required this.onFindPackage,
    required this.onBrowse,
    required this.onNetworkTap,
  });

  final GlobalKey finderKey;
  final GlobalKey browseKey;
  final VoidCallback onFindPackage;
  final VoidCallback onBrowse;
  final ValueChanged<MobileNetwork> onNetworkTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        final copy = _HeroCopy(
          wide: wide,
          onFindPackage: onFindPackage,
          onBrowse: onBrowse,
        );
        final visual = _HeroVisual(onNetworkTap: onNetworkTap);

        if (wide) {
          return Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.primaryBright,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Stack(
              children: [
                const Positioned.fill(child: _HeroRings()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(42, 36, 30, 32),
                  child: Row(
                    children: [
                      Expanded(flex: 5, child: copy),
                      const SizedBox(width: 24),
                      Expanded(flex: 4, child: visual),
                    ],
                  ),
                ),
              ],
            ),
          );
        }

        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.primaryBright,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Stack(
            children: [
              const Positioned.fill(child: _HeroRings()),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    copy,
                    const SizedBox(height: 16),
                    SizedBox(height: 205, child: visual),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({
    required this.wide,
    required this.onFindPackage,
    required this.onBrowse,
  });

  final bool wide;
  final VoidCallback onFindPackage;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome Back',
          style: TextStyle(
            color: AppColors.primaryDeep,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'MOBILE PACKAGES  •  MADE SIMPLE',
          style: TextStyle(
            color: AppColors.primaryDeep.withValues(alpha: 0.78),
            fontSize: wide ? 11 : 9,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'JUST ADD\nDATA.',
          style: TextStyle(
            color: AppColors.primaryDeep,
            fontSize: wide ? 62 : 44,
            fontWeight: FontWeight.w900,
            height: 0.88,
            letterSpacing: -2.8,
          ),
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(
            'Find the right call, SMS and internet package from every major '
            'network. Compare it, pick it, and subscribe without the clutter.',
            style: TextStyle(
              color: AppColors.primaryDeep.withValues(alpha: 0.8),
              fontSize: wide ? 14 : 12,
              height: 1.42,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _HeroButton(
              label: 'Find my package',
              icon: Icons.arrow_forward_rounded,
              filled: true,
              onTap: onFindPackage,
            ),
            _HeroButton(
              label: 'Browse networks',
              icon: Icons.grid_view_rounded,
              filled: false,
              onTap: onBrowse,
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroButton extends StatelessWidget {
  const _HeroButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: filled ? AppColors.primaryDeep : Colors.transparent,
        borderRadius: BorderRadius.circular(99),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: AppColors.primaryDeep, width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: filled ? Colors.white : AppColors.primaryDeep,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Icon(
                  icon,
                  size: 16,
                  color: filled ? Colors.white : AppColors.primaryDeep,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroRings extends StatelessWidget {
  const _HeroRings();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          right: -68,
          top: -82,
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryDeep.withValues(alpha: 0.16),
                width: 34,
              ),
            ),
          ),
        ),
        Positioned(
          left: -95,
          bottom: -110,
          child: Container(
            width: 210,
            height: 210,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
                width: 24,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroVisual extends StatelessWidget {
  const _HeroVisual({required this.onNetworkTap});

  final ValueChanged<MobileNetwork> onNetworkTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 210,
          height: 210,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primaryDeep.withValues(alpha: 0.94),
          ),
        ),
        Positioned(
          top: 10,
          left: 6,
          child: _FloatingNetwork(
            network: MobileNetwork.jazz,
            angle: -0.08,
            onTap: onNetworkTap,
          ),
        ),
        Positioned(
          top: 2,
          right: 4,
          child: _FloatingNetwork(
            network: MobileNetwork.zong,
            angle: 0.08,
            onTap: onNetworkTap,
          ),
        ),
        Positioned(
          bottom: 8,
          left: 22,
          child: _FloatingNetwork(
            network: MobileNetwork.telenor,
            angle: 0.04,
            onTap: onNetworkTap,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDeep.withValues(alpha: 0.18),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '98%',
                style: TextStyle(
                  color: AppColors.primaryDeep,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'MATCH RATE',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FloatingNetwork extends StatelessWidget {
  const _FloatingNetwork({
    required this.network,
    required this.angle,
    required this.onTap,
  });

  final MobileNetwork network;
  final double angle;
  final ValueChanged<MobileNetwork> onTap;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Transform.rotate(
        angle: angle,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            onTap: () => onTap(network),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 84,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDeep.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    network.cardAsset,
                    height: 54,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    network.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryDeep,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickNetworkStrip extends StatelessWidget {
  const _QuickNetworkStrip({required this.onNetworkTap});

  final ValueChanged<MobileNetwork> onNetworkTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 15),
      child: SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            const Center(
              child: Text(
                'QUICK ACCESS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.primaryDeep,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            for (final network in MobileNetwork.all)
              Padding(
                padding: const EdgeInsets.only(left: 7),
                child: Semantics(
                  label: network.name,
                  button: true,
                  child: InkWell(
                    onTap: () => onNetworkTap(network),
                    borderRadius: BorderRadius.circular(99),
                    child: NetworkLogo(
                      asset: network.cardAsset,
                      size: 34,
                      padding: 5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ValueMarquee extends StatelessWidget {
  const _ValueMarquee();

  @override
  Widget build(BuildContext context) {
    const values = [
      'FRESH OFFERS',
      'ALL NETWORKS',
      'ONE-TAP SUBSCRIBE',
      '30-DAY FRESH OFFERS',
      'HELP CENTER INCLUDED',
    ];
    return Container(
      color: AppColors.primaryDeep,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var index = 0; index < values.length; index++) ...[
              Text(
                values[index],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 13),
                child: Icon(
                  Icons.north_east_rounded,
                  color: AppColors.primaryBright,
                  size: 15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FinderSection extends StatelessWidget {
  const _FinderSection({
    super.key,
    required this.usage,
    required this.priority,
    required this.frequency,
    required this.recommendations,
    required this.onUsageChanged,
    required this.onPriorityChanged,
    required this.onFrequencyChanged,
    required this.onNetworkTap,
  });

  final String usage;
  final String priority;
  final String frequency;
  final List<MobileNetwork> recommendations;
  final ValueChanged<String> onUsageChanged;
  final ValueChanged<String> onPriorityChanged;
  final ValueChanged<String> onFrequencyChanged;
  final ValueChanged<MobileNetwork> onNetworkTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryDeep,
      padding: const EdgeInsets.fromLTRB(18, 40, 18, 44),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 760;
          final questions = _FinderQuestions(
            usage: usage,
            priority: priority,
            frequency: frequency,
            onUsageChanged: onUsageChanged,
            onPriorityChanged: onPriorityChanged,
            onFrequencyChanged: onFrequencyChanged,
          );
          final matches = _MatchCards(
            networks: recommendations,
            onNetworkTap: onNetworkTap,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'FIND YOUR FIT',
                style: TextStyle(
                  color: AppColors.primaryBright,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'THREE QUESTIONS.\nTHREE NETWORKS.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: wide ? 43 : 31,
                  fontWeight: FontWeight.w900,
                  height: 0.98,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 470),
                child: Text(
                  'Tell us how you use your phone. We will point you toward the '
                  'networks and packages that fit your routine.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: questions),
                    const SizedBox(width: 28),
                    Expanded(flex: 5, child: matches),
                  ],
                )
              else ...[
                questions,
                const SizedBox(height: 30),
                matches,
              ],
            ],
          );
        },
      ),
    );
  }
}

class _FinderQuestions extends StatelessWidget {
  const _FinderQuestions({
    required this.usage,
    required this.priority,
    required this.frequency,
    required this.onUsageChanged,
    required this.onPriorityChanged,
    required this.onFrequencyChanged,
  });

  final String usage;
  final String priority;
  final String frequency;
  final ValueChanged<String> onUsageChanged;
  final ValueChanged<String> onPriorityChanged;
  final ValueChanged<String> onFrequencyChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Question(
          number: '01',
          question: 'How do you use your phone?',
          options: const ['Light', 'Everyday', 'Heavy'],
          value: usage,
          onChanged: onUsageChanged,
        ),
        const SizedBox(height: 18),
        _Question(
          number: '02',
          question: 'What matters most?',
          options: const ['Minutes', 'Data', 'Balance'],
          value: priority,
          onChanged: onPriorityChanged,
        ),
        const SizedBox(height: 18),
        _Question(
          number: '03',
          question: 'How often do you recharge?',
          options: const ['Weekly', 'Monthly', 'Flexible'],
          value: frequency,
          onChanged: onFrequencyChanged,
        ),
      ],
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({
    required this.number,
    required this.question,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String number;
  final String question;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              number,
              style: const TextStyle(
                color: AppColors.primaryBright,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                question,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              _ChoiceChip(
                label: option,
                selected: option == value,
                onTap: () => onChanged(option),
              ),
          ],
        ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primaryBright : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppColors.primaryBright
                    : Colors.white.withValues(alpha: 0.22),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.primaryDeep : Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchCards extends StatelessWidget {
  const _MatchCards({required this.networks, required this.onNetworkTap});

  final List<MobileNetwork> networks;
  final ValueChanged<MobileNetwork> onNetworkTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR TOP MATCHES',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Based on your answers',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.58),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          for (var index = 0; index < networks.length; index++) ...[
            _MatchCard(
              network: networks[index],
              score: 98 - index * 4,
              onTap: () => onNetworkTap(networks[index]),
            ),
            if (index != networks.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _MatchCard extends StatelessWidget {
  const _MatchCard({
    required this.network,
    required this.score,
    required this.onTap,
  });

  final MobileNetwork network;
  final int score;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryBright,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 68,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(network.cardAsset, fit: BoxFit.contain),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$score% MATCH',
                      style: const TextStyle(
                        color: AppColors.primaryDeep,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      network.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryDeep,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Call • SMS • Internet',
                      maxLines: 2,
                      style: TextStyle(
                        color: AppColors.primaryDeep,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.add_circle_rounded,
                color: AppColors.primaryDeep,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackageSection extends StatelessWidget {
  const _PackageSection({
    super.key,
    required this.networks,
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
    required this.onNetworkTap,
  });

  final List<MobileNetwork> networks;
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final ValueChanged<MobileNetwork> onNetworkTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF4F8ED),
      padding: const EdgeInsets.fromLTRB(18, 42, 18, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'OUR COMPANIES',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.7,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Text(
                  '${networks.length} COMPAN${networks.length == 1 ? 'Y' : 'IES'}',
                  style: const TextStyle(
                    color: AppColors.primaryDeep,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          const Text(
            'ALL NETWORKS.\nONE SIMPLE HOME.',
            style: TextStyle(
              color: AppColors.primaryDeep,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              height: 0.96,
              letterSpacing: -1.5,
            ),
          ),
          const SizedBox(height: 13),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Text(
              'Compare our partner companies, browse their packages and activate '
              'the offer that fits you.',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 22),
          _PackageSearch(
            controller: controller,
            query: query,
            onChanged: onChanged,
            onClear: onClear,
          ),
          const SizedBox(height: 24),
          if (networks.isEmpty)
            _EmptySearch(query: query, onClear: onClear)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final columns = constraints.maxWidth >= 780
                    ? 3
                    : constraints.maxWidth >= 500
                    ? 2
                    : 1;
                final itemHeight =
                    280 + (textScale - 1).clamp(0.0, 2.0).toDouble() * 150;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: itemHeight,
                  ),
                  itemCount: networks.length,
                  itemBuilder: (context, index) {
                    final network = networks[index];
                    return _NetworkCard(
                      network: network,
                      index: index,
                      onTap: () => onNetworkTap(network),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class _PackageSearch extends StatelessWidget {
  const _PackageSearch({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search companies',
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _NetworkCard extends StatelessWidget {
  const _NetworkCard({
    required this.network,
    required this.index,
    required this.onTap,
  });

  final MobileNetwork network;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: network.name,
      image: true,
      button: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: network.primaryColor.withValues(alpha: 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow.withValues(alpha: 0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _CompanyBrand(network: network, index: index),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          network.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.primaryDeep,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                      _RoundArrow(color: network.primaryColor),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Mobile network partner',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _ServiceChip(label: 'Call', icon: Icons.call_rounded),
                      _ServiceChip(label: 'SMS', icon: Icons.sms_rounded),
                      _ServiceChip(
                        label: 'Internet',
                        icon: Icons.language_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryDeep,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Expanded(
                          child: Text(
                            'View latest offers',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: AppColors.primaryBright,
                          size: 15,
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
    );
  }
}

class _CompanyBrand extends StatelessWidget {
  const _CompanyBrand({required this.network, required this.index});

  final MobileNetwork network;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: network.backgroundColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COMPANY ${(index + 1).toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: network.primaryDarkColor,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const Spacer(),
                const Row(
                  children: [
                    _LiveDot(),
                    SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'LIVE OFFERS',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryDeep,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Image.asset(
            network.cardAsset,
            width: 100,
            height: 76,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: AppColors.success,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _RoundArrow extends StatelessWidget {
  const _RoundArrow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const Icon(
        Icons.arrow_outward_rounded,
        color: Colors.white,
        size: 16,
      ),
    );
  }
}

class _ServiceChip extends StatelessWidget {
  const _ServiceChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.outline.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primary, size: 12),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryDeep,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch({required this.query, required this.onClear});

  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(
            Icons.search_off_rounded,
            color: AppColors.primary,
            size: 38,
          ),
          const SizedBox(height: 10),
          Text(
            'No network found for "$query"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: onClear, child: const Text('Clear search')),
        ],
      ),
    );
  }
}

class _HomeFeatureCard extends StatelessWidget {
  const _HomeFeatureCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryBright,
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 30),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          const heading = Text(
            'EVERY OFFER,\n BEAUTIFULLY SIMPLE.',
            style: TextStyle(
              color: AppColors.primaryDeep,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              height: 0.98,
              letterSpacing: -1.2,
            ),
          );
          const details = _FeatureDetails();

          if (wide) {
            return const Row(
              children: [
                Expanded(flex: 5, child: heading),
                SizedBox(width: 28),
                Expanded(flex: 4, child: details),
              ],
            );
          }
          return const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, SizedBox(height: 20), details],
          );
        },
      ),
    );
  }
}

class _FeatureDetails extends StatelessWidget {
  const _FeatureDetails();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        _FeatureRow(
          icon: Icons.compare_arrows_rounded,
          label: 'Compare every network in one place',
        ),
        SizedBox(height: 12),
        _FeatureRow(
          icon: Icons.bolt_rounded,
          label: 'Subscribe with a single tap',
        ),
        SizedBox(height: 12),
        _FeatureRow(
          icon: Icons.favorite_rounded,
          label: 'Save the offers you want to revisit',
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryDeep, size: 18),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primaryDeep,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryDeep,
      padding: const EdgeInsets.fromLTRB(18, 28, 18, 30),
      child: Column(
        children: [
          const Text(
            'ALL NETWORK PACKAGES',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Fresh offers from Jazz, Warid, Ufone, Telenor, Zong and PTCL.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.62),
              fontSize: 10,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'VERSION 3.0.12',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.44),
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _MainDrawer extends StatelessWidget {
  const _MainDrawer();

  @override
  Widget build(BuildContext context) {
    return PremiumBackdrop(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadow.withValues(alpha: 0.35),
                          offset: const Offset(2, 3),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(13),
                      child: Image.asset(
                        'assets/images/app_icon.png',
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        semanticLabel: 'All Network Packages logo',
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ALL NETWORK',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Text(
                          'PACKAGES',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(indent: 20, endIndent: 20),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _DrawerItem(
                    icon: Icons.share_rounded,
                    label: 'Share this app',
                    onTap: () => _select(context, () => _shareApp(context)),
                  ),
                  _DrawerItem(
                    icon: Icons.star_rounded,
                    label: 'Support us',
                    onTap: () =>
                        _select(context, () => _showRateDialog(context)),
                  ),
                  _DrawerItem(
                    icon: Icons.privacy_tip_rounded,
                    label: 'Privacy policy',
                    onTap: () =>
                        _select(context, () => _openPrivacyPolicy(context)),
                  ),
                  _DrawerItem(
                    icon: Icons.info_rounded,
                    label: 'About',
                    onTap: () =>
                        _select(context, () => _showAboutDialog(context)),
                  ),
                  _DrawerItem(
                    icon: Icons.power_settings_new_rounded,
                    label: 'Exit',
                    onTap: () => _select(context, SystemNavigator.pop),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: Text(
                'VERSION 3.0.12',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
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

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _shareApp(BuildContext context) async {
    try {
      await AppActions.share(
        'All Network Packages',
        'All Network Packages\n\n'
            'Get CALL, SMS and INTERNET packages of any network (Jazz, Warid, '
            'Ufone, Telenor, Zong). Download from the Play Store:\n\n'
            'https://play.google.com/store/apps/details?id=com.studio.pak.allsimpackages2026',
      );
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'Sharing is not available right now.');
      }
    }
  }

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    try {
      await AppActions.openUrl(AppActions.privacyPolicyUrl);
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, 'The privacy policy could not be opened.');
      }
    }
  }

  Future<void> _showRateDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rate this app'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/ratestars.webp',
                width: 100,
                height: 100,
              ),
              const SizedBox(height: 16),
              const Text(
                'If you enjoy using this app, would you mind taking a moment to '
                'rate it? It will not take more than a minute.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('rate'),
            child: const Text('Rate'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Not now'),
          ),
        ],
      ),
    );
    if (result == 'rate') {
      try {
        await AppActions.openUrl(AppActions.playStoreUrl);
      } catch (_) {
        if (context.mounted) {
          _showMessage(context, 'The Play Store could not be opened.');
        }
      }
    }
  }

  Future<void> _showAboutDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('About'),
        content: const Text(
          'All Network Packages\nversion: 3.0.12\n\n'
          'The latest Call, SMS, Internet and other offers from all major '
          'networks in Pakistan. Packages are updated at the end of each month.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
