import 'dart:async';

import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'package_repository.dart';
import 'premium_ui.dart';
import 'splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final repository = SqlitePackageRepository();
  try {
    await repository.initialize();
    // Quietly pull the admin-published package catalog when the server
    // has a newer version. Offline installs simply keep the bundled data.
    unawaited(repository.syncPackages());
    runApp(AllNetworkPackagesApp(repository: repository));
  } catch (error) {
    runApp(StartupFailureApp(error: error));
  }
}

class AllNetworkPackagesApp extends StatelessWidget {
  const AllNetworkPackagesApp({required this.repository, super.key});

  final PackageRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'All Network Packages',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: SplashScreen(repository: repository),
    );
  }
}

class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'All Network Packages',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: PremiumBackdrop(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandEmblem(size: 110),
                    const SizedBox(height: 24),
                    const Text(
                      'Unable to load the app',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'The package database could not be loaded.\n$error',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        height: 1.45,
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
