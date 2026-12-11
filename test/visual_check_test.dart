import 'package:allnetworkpackages/app_theme.dart';
import 'package:allnetworkpackages/home_screen.dart';
import 'package:allnetworkpackages/models.dart';
import 'package:allnetworkpackages/package_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    // Skip the first-launch disclaimer dialog in tests.
    SharedPreferences.setMockInitialValues({
      'tool_disclaimer_shown_v1': true,
    });
  });
  testWidgets('renders the premium home screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: HomeScreen(repository: _VisualRepository()),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('_visual_home.png'),
    );
  });

  testWidgets('renders the company directory', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: HomeScreen(repository: _VisualRepository()),
      ),
    );
    await tester.pumpAndSettle();

    final homeScrollable = find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('OUR COMPANIES'),
      500,
      scrollable: homeScrollable,
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('_visual_companies.png'),
    );
  });
}

class _VisualRepository implements PackageRepository {
  @override
  Future<void> initialize() async {}

  @override
  Future<List<OfferCategory>> getCategories(int networkId) async =>
      OfferCategory.forNetwork(networkId);

  @override
  Future<List<NetworkPackage>> getPackages({
    required int networkId,
    required int offerId,
  }) async => const [];

  @override
  Future<List<NetworkPackage>> getFavorites(int networkId) async => const [];

  @override
  Future<bool> isFavorite(NetworkPackage package) async => false;

  @override
  Future<bool> addFavorite(NetworkPackage package) async => true;

  @override
  Future<void> clearFavorites(int networkId) async {}

  @override
  Future<PackageSyncResult> syncPackages({bool force = false}) async =>
      const PackageSyncResult(
        updated: false,
        version: 0,
        message: 'Visual repository does not sync.',
      );

  @override
  Future<void> close() async {}
}
