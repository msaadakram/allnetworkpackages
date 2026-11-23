import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';
import 'home_screen.dart';
import 'package_repository.dart';
import 'premium_ui.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({required this.repository, super.key});

  final PackageRepository repository;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;

  late final AnimationController _entrance;
  late final Animation<double> _emblemFade;
  late final Animation<double> _emblemScale;
  late final Animation<double> _textFade;
  late final Animation<double> _textSlide;
  late final Animation<double> _loadingFade;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _emblemFade = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    );
    _emblemScale = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(0.0, 0.72, curve: Curves.easeOutBack),
    );
    _textFade = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(0.3, 0.8, curve: Curves.easeOutCubic),
    );
    _textSlide = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(0.3, 1.0, curve: Curves.easeOutCubic),
    );
    _loadingFade = CurvedAnimation(
      parent: _entrance,
      curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
    );

    _timer = Timer(const Duration(milliseconds: 1450), _openMain);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _entrance.dispose();
    super.dispose();
  }

  void _openMain() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, _, _) => HomeScreen(repository: widget.repository),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            ),
            child: child,
          );
        },
      ),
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
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (context, _) {
                        final scale = 0.55 + 0.45 * _emblemScale.value;
                        return Opacity(
                          opacity: _emblemFade.value,
                          child: Transform.scale(
                            scale: scale,
                            child: const BrandEmblem(size: 116, depth: 10),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 26),
                    AnimatedBuilder(
                      animation: _entrance,
                      builder: (context, child) {
                        final slide = 1 - _textSlide.value;
                        return Opacity(
                          opacity: _textFade.value,
                          child: Transform.translate(
                            offset: Offset(0, slide * 18),
                            child: child,
                          ),
                        );
                      },
                      child: const Column(
                        children: [
                          Text(
                            'All Network Packages',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 25,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'LATEST OFFERS FROM EVERY NETWORK',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    FadeTransition(
                      opacity: _loadingFade,
                      child: const Column(
                        children: [
                          PremiumLoadingIndicator(size: 46),
                          SizedBox(height: 16),
                          PremiumShimmerText(
                            'LOADING',
                            baseColor: AppColors.primary,
                            highlightColor: AppColors.primaryBright,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.6,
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
      ),
    );
  }
}
