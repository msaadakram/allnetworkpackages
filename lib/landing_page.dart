import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'premium_ui.dart';

/// Purple-themed e-commerce landing page matching the NEXORA mockup.
class NexoraLandingPage extends StatelessWidget {
  const NexoraLandingPage({super.key});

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
      child: const Scaffold(
        backgroundColor: Colors.transparent,
        body: _NexoraLandingView(),
      ),
    );
  }
}

class _NexoraLandingView extends StatelessWidget {
  const _NexoraLandingView();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Purple gradient background matching the reference
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFC6BECD), // Light top-left
                Color(0xFFD4CBE6), // Light top-right
                Color(0xFFEDE8F0), // Light center
                Color(0xFFDCE7F8), // Bottom-center
                Color(0xFFF6F6F6), // Bottom-right
              ],
              stops: [0.0, 0.25, 0.5, 0.75, 1.0],
            ),
          ),
        ),
        // Soft purple orbs
        const Positioned(
          top: -100,
          left: -150,
          child: _PurpleOrb(size: 280, color: Color(0xFF9C7FD3), opacity: 0.3),
        ),
        const Positioned(
          top: 200,
          right: -180,
          child: _PurpleOrb(size: 240, color: Color(0xFFA185D0), opacity: 0.25),
        ),
        const Positioned(
          bottom: -150,
          left: -120,
          child: _PurpleOrb(size: 300, color: Color(0xFF8F77CF), opacity: 0.2),
        ),
        // Content
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: CustomScrollView(
                slivers: [
                  // Production-style site header. The previous browser-dot row was
                  // a reference artifact; it did not communicate navigation.
                  const SliverToBoxAdapter(child: _NexoraHeader()),
                  // Hero section
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(28, 28, 28, 0),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _EyebrowLabel(label: 'NEW COLLECTION  •  2026'),
                          const SizedBox(height: 15),
                          // Headline - "Define Your Style"
                          Text(
                            'Define Your',
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              height: 1.08,
                              letterSpacing: -1.5,
                              color: Color(0xFF4B4B4B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          // Headline - "Own Your World" in purple gradient
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color(0xFF9B7ED2),
                                Color(0xFFA185D0),
                                Color(0xFF9C7FD3),
                                Color(0xFF8F77CF),
                              ],
                            ).createShader(bounds),
                            child: Text(
                              'Style',
                              style: const TextStyle(
                                fontSize: 42,
                                fontWeight: FontWeight.w700,
                                height: 1.08,
                                letterSpacing: -1.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Own Your World',
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w700,
                              height: 1.08,
                              letterSpacing: -1.5,
                              color: Color(0xFF9376D0),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Premium essentials selected for effortless everyday style — '
                            'with free shipping, easy returns and quality you can feel.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 54,
                            child: GradientActionButton(
                              label: 'Explore Now',
                              gradientColors: const [
                                Color(0xFF9B7ED2),
                                Color(0xFF7656BC),
                              ],
                              shadowColor: const Color(0xFF7656BC),
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Explore Now tapped'),
                                  ),
                                );
                              },
                              compact: true,
                            ),
                          ),
                          const SizedBox(height: 36),
                          const _FeaturedProducts(),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 40)),
                  // "Where Comfort Meets Confidence" card
                  SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: NeumorphicSurface(
                          radius: 28,
                          depth: 10,
                          shadowColor: const Color(0xFF8F77CF),
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'WHERE COMFORT',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Meets Confidence',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                  letterSpacing: -0.6,
                                  color: Color(0xFF0B1935),
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'OUR MISSION',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.6,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'We believe fashion should be accessible to everyone. Our curated collection brings you premium styles at affordable prices, ensuring you look confident and comfortable every day.',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 14,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Wrap(
                                spacing: 28,
                                runSpacing: 16,
                                children: [
                                  _FeatureItem(
                                    icon: Icons.check_circle,
                                    label: 'Free Shipping',
                                  ),
                                  _FeatureItem(
                                    icon: Icons.check_circle,
                                    label: 'Easy Returns',
                                  ),
                                  _FeatureItem(
                                    icon: Icons.check_circle,
                                    label: 'Quality Assured',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  // Features section grid
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'FEATURES',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Curated Collections',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                              letterSpacing: -0.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final useTwoColumns = constraints.maxWidth >= 600;
                              final cardWidth = useTwoColumns
                                  ? (constraints.maxWidth - 16) / 2
                                  : constraints.maxWidth;
                              return Wrap(
                                spacing: 16,
                                runSpacing: 16,
                                children: List.generate(4, (index) {
                                  return SizedBox(
                                    width: cardWidth,
                                    child: _FeatureCard(
                                      title: _featureTitles[index],
                                      description: _featureDescriptions[index],
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 32)),
                  // Footer section
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CONNECT',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Stay in the Loop',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              letterSpacing: -0.4,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Subscribe to our newsletter for the latest drops, trends, and exclusive offers.',
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 14,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 20),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final emailField = ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 56,
                                ),
                                child: NeumorphicInset(
                                  radius: 16,
                                  depth: 4,
                                  shadowColor: const Color(0xFF8F77CF),
                                  child: const TextField(
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    textInputAction: TextInputAction.done,
                                    decoration: InputDecoration(
                                      hintText: 'Enter your email',
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                              final subscribeButton = SizedBox(
                                width: constraints.maxWidth < 560
                                    ? constraints.maxWidth
                                    : 230,
                                height: 56,
                                child: GradientActionButton(
                                  label: 'Subscribe',
                                  gradientColors: const [
                                    Color(0xFF9B7ED2),
                                    Color(0xFF7656BC),
                                  ],
                                  shadowColor: const Color(0xFF7656BC),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Subscribed!'),
                                      ),
                                    );
                                  },
                                  compact: true,
                                ),
                              );

                              if (constraints.maxWidth < 560) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    emailField,
                                    const SizedBox(height: 12),
                                    subscribeButton,
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  Expanded(child: emailField),
                                  const SizedBox(width: 12),
                                  subscribeButton,
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NexoraHeader extends StatelessWidget {
  const _NexoraHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF9B7ED2), Color(0xFF7656BC)],
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6E56B9).withValues(alpha: 0.25),
                  offset: const Offset(0, 7),
                  blurRadius: 16,
                ),
              ],
            ),
            child: const Icon(
              Icons.shopping_bag_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Text(
              'NEXORA',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Color(0xFF0B1935),
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
          if (MediaQuery.sizeOf(context).width >= 600) ...[
            const _NavLink(label: 'New in'),
            const SizedBox(width: 24),
            const _NavLink(label: 'Collections'),
            const SizedBox(width: 24),
            const _NavLink(label: 'Our story'),
            const SizedBox(width: 20),
          ],
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
            ),
            child: const Icon(
              Icons.shopping_bag_outlined,
              color: Color(0xFF0B1935),
              size: 21,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        color: Color(0xFF45506A),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _EyebrowLabel extends StatelessWidget {
  const _EyebrowLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF9B7ED2).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: const Color(0xFF9B7ED2).withValues(alpha: 0.18),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Color(0xFF7656BC),
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

/// The product showcase becomes a vertical composition on phones and a
/// two-column composition once there is enough horizontal room.
class _FeaturedProducts extends StatelessWidget {
  const _FeaturedProducts();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useRow = constraints.maxWidth >= 600;
        final showcase = _ProductShowcase(height: useRow ? 240 : 220);
        final details = const _ProductDetails();

        if (useRow) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 3, child: showcase),
              const SizedBox(width: 20),
              Expanded(flex: 2, child: details),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [showcase, const SizedBox(height: 16), details],
        );
      },
    );
  }
}

class _ProductShowcase extends StatelessWidget {
  const _ProductShowcase({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 24,
      depth: 8,
      shadowColor: const Color(0xFF8F77CF),
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(24)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF8F8F8), Color(0xFFEDEDF7)],
                ),
              ),
              child: const Center(
                child: Icon(Icons.favorite, size: 48, color: Color(0xFF9C7FD3)),
              ),
            ),
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF6E56B9),
                  borderRadius: BorderRadius.circular(99),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6E56B9).withValues(alpha: 0.4),
                      offset: const Offset(0, 4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Text(
                  '₨ 2,999',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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

class _ProductDetails extends StatelessWidget {
  const _ProductDetails();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProductInfoCard(
          title: 'Luxury Luxe Sneakers',
          description:
              'Premium comfort meets style. Available in multiple colors.',
        ),
        SizedBox(height: 12),
        _ProductInfoCard(
          title: 'Classic Jeans',
          description:
              'Timeless fit with modern details. Perfect for any occasion.',
        ),
      ],
    );
  }
}

class _ProductInfoCard extends StatelessWidget {
  const _ProductInfoCard({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 20,
      depth: 6,
      shadowColor: const Color(0xFF8F77CF),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF0B1935),
              fontSize: 16,
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

// Feature item widget
class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: const Color(0xFF9C7FD3), size: 18),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF0B1935),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

// Purple orb background element
class _PurpleOrb extends StatelessWidget {
  const _PurpleOrb({
    required this.size,
    required this.color,
    required this.opacity,
  });

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity + 0.15),
              color.withValues(alpha: opacity * 0.7),
              color.withValues(alpha: opacity * 0.3),
            ],
            stops: const [0, 0.55, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6E56B9).withValues(alpha: opacity * 0.5),
              offset: const Offset(0, 8),
              blurRadius: 20,
            ),
          ],
        ),
      ),
    );
  }
}

// Feature card widget
class _FeatureCard extends StatelessWidget {
  const _FeatureCard({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 22,
      depth: 6,
      shadowColor: const Color(0xFF8F77CF),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF0B1935),
              fontSize: 16,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

// Feature titles and descriptions
const List<String> _featureTitles = [
  'Premium Materials',
  'Sustainable Fashion',
  'Modern Designs',
  'Global Shipping',
];

const List<String> _featureDescriptions = [
  'Crafted with the finest sustainable fabrics sourced ethically worldwide.',
  'Eco-conscious production with carbon-neutral shipping options.',
  'Contemporary styles designed for everyday wear and special occasions.',
  'Delivered to your doorstep with tracking and easy returns.',
];
