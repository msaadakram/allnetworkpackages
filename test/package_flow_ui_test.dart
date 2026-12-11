import 'package:allnetworkpackages/app_theme.dart';
import 'package:allnetworkpackages/favorites_screen.dart';
import 'package:allnetworkpackages/home_screen.dart';
import 'package:allnetworkpackages/models.dart';
import 'package:allnetworkpackages/network_screen.dart';
import 'package:allnetworkpackages/official_webview_screen.dart';
import 'package:allnetworkpackages/package_detail_screen.dart';
import 'package:allnetworkpackages/package_repository.dart';
import 'package:allnetworkpackages/package_screen.dart';

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    // Skip the first-launch disclaimer dialog in tests.
    SharedPreferences.setMockInitialValues({'tool_disclaimer_shown_v1': true});
  });

  group('package flow UI', () {
    testWidgets('package list, search, and detail fit at 320px with 2x text', (
      tester,
    ) async {
      final repository = FakePackageRepository(packages: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        PackageScreen(
          network: MobileNetwork.jazz,
          category: testCategory,
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Daily Test Bundle'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily Test Bundle'));
      await tester.pumpAndSettle();

      expect(find.text('Package details'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('VALIDITY'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      final detailLabels = tester.widgetList<Text>(find.text('VALIDITY'));
      expect(detailLabels, isNotEmpty);
      expect(
        detailLabels.every((label) => (label.style?.fontSize ?? 0) >= 11),
        isTrue,
      );

      final activateTop = tester.getTopLeft(find.text('Activate'));
      final shareTop = tester.getTopLeft(find.byIcon(Icons.share_rounded));
      expect(shareTop.dy, greaterThan(activateTop.dy));
      expect(tester.takeException(), isNull);
    });

    testWidgets('home and network screens fit at 320px with 2x text', (
      tester,
    ) async {
      final repository = FakePackageRepository(packages: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        HomeScreen(repository: repository),
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.pumpAndSettle();

      expect(find.text('Welcome Back'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final menuSemantics = tester.getSemantics(find.byTooltip('Open menu'));
      expect(
        menuSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );

      await tester.tap(find.byTooltip('Open menu'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tapAt(const Offset(315, 300));
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Traverse the complete redesigned home page so the network
      // grid and footer are all laid out.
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
      expect(find.text('OUR COMPANIES'), findsOneWidget);
      expect(find.text('6 COMPANIES'), findsOneWidget);
      expect(find.text(MobileNetwork.jazz.tagline), findsOneWidget);
      expect(find.text('LIVE OFFERS'), findsNWidgets(6));
      expect(find.text('Call'), findsNWidgets(6));
      expect(find.text('SMS'), findsNWidgets(6));
      expect(find.text('Internet'), findsNWidgets(6));
      expect(find.text('View latest offers'), findsNWidgets(6));
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('ALL NETWORK PACKAGES'),
        500,
        scrollable: homeScrollable,
      );
      await tester.pumpAndSettle();
      expect(find.text('ALL NETWORK PACKAGES'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await _pumpFlowScreen(
        tester,
        NetworkScreen(network: MobileNetwork.jazz, repository: repository),
        size: const Size(320, 568),
        textScale: 2,
      );
      await tester.pumpAndSettle();
      expect(find.text('Jazz Offers'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.text('Offer categories'),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(repository.packageRequests, 0);
    });

    testWidgets('official packages page opens in webview', (tester) async {
      final repository = FakePackageRepository(packages: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        NetworkScreen(network: MobileNetwork.jazz, repository: repository),
        size: const Size(390, 1200),
        textScale: 1,
      );
      await tester.pumpAndSettle();

      expect(find.text('Official Packages Page'), findsOneWidget);
      expect(
        MobileNetwork.jazz.officialPackagesUrl,
        'https://www.jazz.com.pk/packages',
      );

      await tester.tap(find.text('Official Packages Page'));
      // Do not pumpAndSettle: the WebView load/progress never completes
      // in a widget test. A few frames are enough to verify navigation.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(OfficialWebViewScreen), findsOneWidget);
      expect(find.text('Jazz Official Packages'), findsOneWidget);
      // A real WebView platform only exists on device; in tests the
      // screen must degrade to its error state instead of crashing.
      expect(
        find.byType(WebViewWidget).evaluate().isNotEmpty ||
            find.text('Could not load page').evaluate().isNotEmpty,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('company card opens its network offers', (tester) async {
      final repository = FakePackageRepository(packages: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        HomeScreen(repository: repository),
        size: const Size(390, 844),
        textScale: 1,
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

      final jazzAction = find.text('View latest offers').first;
      await tester.ensureVisible(jazzAction);
      await tester.tap(jazzAction);
      await tester.pumpAndSettle();

      expect(find.text('Jazz Offers'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rate dialog is scroll-safe at 320px with 2x text', (
      tester,
    ) async {
      final repository = FakePackageRepository();

      await _pumpFlowScreen(
        tester,
        HomeScreen(repository: repository),
        size: const Size(320, 420),
        textScale: 2,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Open menu'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Support us'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Support us').hitTestable());
      await tester.pumpAndSettle();

      expect(find.text('Rate this app'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('package error state is scroll-safe and can retry', (
      tester,
    ) async {
      final repository = FakePackageRepository(
        packages: const [testPackage],
        failPackagesOnce: true,
      );

      await _pumpFlowScreen(
        tester,
        PackageScreen(
          network: MobileNetwork.jazz,
          category: testCategory,
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load packages'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('Retry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Test Bundle'), findsOneWidget);
      expect(repository.packageRequests, 2);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'favorites error state retries and empty state is scroll-safe',
      (tester) async {
        final repository = FakePackageRepository(failFavoritesOnce: true);

        await _pumpFlowScreen(
          tester,
          FavoritesScreen(network: MobileNetwork.jazz, repository: repository),
          size: const Size(320, 420),
        );
        await tester.pumpAndSettle();

        expect(find.text('Could not load favorites'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Retry'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        expect(find.text('No favorite packages yet'), findsOneWidget);
        expect(find.byType(SingleChildScrollView), findsOneWidget);
        expect(repository.favoriteRequests, 2);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('clear favorites requires confirmation', (tester) async {
      final repository = FakePackageRepository(favorites: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        FavoritesScreen(network: MobileNetwork.jazz, repository: repository),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      await tester.tap(find.byTooltip('Clear favorites'));
      await tester.pumpAndSettle();

      expect(find.text('Clear favorites?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(repository.clearRequests, 0);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.clearRequests, 0);
      expect(find.text('Daily Test Bundle'), findsOneWidget);

      await tester.tap(find.byTooltip('Clear favorites'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Clear favorites'));
      await tester.tap(find.text('Clear favorites'));
      await tester.pumpAndSettle();

      expect(repository.clearRequests, 1);
      expect(find.text('No favorite packages yet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('saved favorite state is exposed to accessibility', (
      tester,
    ) async {
      final repository = FakePackageRepository(favorites: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        PackageDetailScreen(
          package: testPackage,
          network: MobileNetwork.jazz,
          repository: repository,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Saved to favorites'), findsNWidgets(2));
      final favoriteSemantics = tester.getSemantics(
        find.byTooltip('Saved to favorites').first,
      );
      expect(
        favoriteSemantics.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('package detail activation dialog is scroll-safe', (
      tester,
    ) async {
      final repository = FakePackageRepository(packages: const [testPackage]);

      await _pumpFlowScreen(
        tester,
        PackageDetailScreen(
          package: testPackage,
          network: MobileNetwork.jazz,
          repository: repository,
        ),
        size: const Size(320, 420),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Activate'));
      await tester.pumpAndSettle();

      expect(find.text('Confirm activation'), findsOneWidget);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> _pumpFlowScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(320, 568),
  double textScale = 2,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: screen,
        ),
      ),
    ),
  );
  await tester.pump();
}

const testCategory = OfferCategory(
  id: 1,
  name: 'Call/Hybrid Offers',
  iconName: 'call',
  networkId: 1,
  kind: OfferCategoryKind.package,
);

const testPackage = NetworkPackage(
  id: 1,
  name: 'Daily Test Bundle',
  onNet: '100',
  offNet: '10',
  sms: '20',
  data: '50',
  validity: '1',
  price: '25',
  sendCode: '*123#',
  activateCode: '*123*1#',
  deactivateCode: '',
  detail: 'Test package details.',
  picture: null,
  offerId: 1,
  networkId: 1,
);

class FakePackageRepository implements PackageRepository {
  FakePackageRepository({
    List<NetworkPackage> packages = const [],
    List<NetworkPackage> favorites = const [],
    this.failPackagesOnce = false,
    this.failFavoritesOnce = false,
  }) : packages = List.of(packages),
       favorites = List.of(favorites);

  final List<NetworkPackage> packages;
  final List<NetworkPackage> favorites;
  bool failPackagesOnce;
  bool failFavoritesOnce;
  int packageRequests = 0;
  int favoriteRequests = 0;
  int clearRequests = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<List<OfferCategory>> getCategories(int networkId) async {
    return OfferCategory.forNetwork(networkId);
  }

  @override
  Future<List<NetworkPackage>> getPackages({
    required int networkId,
    required int offerId,
  }) async {
    packageRequests++;
    if (failPackagesOnce) {
      failPackagesOnce = false;
      throw StateError('Package service unavailable');
    }
    return List.unmodifiable(packages);
  }

  @override
  Future<List<NetworkPackage>> getFavorites(int networkId) async {
    favoriteRequests++;
    if (failFavoritesOnce) {
      failFavoritesOnce = false;
      throw StateError('Favorites service unavailable');
    }
    return List.unmodifiable(favorites);
  }

  @override
  Future<bool> isFavorite(NetworkPackage package) async {
    return favorites.any(
      (favorite) =>
          favorite.name == package.name &&
          favorite.networkId == package.networkId,
    );
  }

  @override
  Future<bool> addFavorite(NetworkPackage package) async {
    if (await isFavorite(package)) return false;
    favorites.add(package);
    return true;
  }

  @override
  Future<void> clearFavorites(int networkId) async {
    clearRequests++;
    favorites.clear();
  }

  @override
  Future<PackageSyncResult> syncPackages({bool force = false}) async =>
      const PackageSyncResult(
        updated: false,
        version: 0,
        message: 'Test repository does not sync.',
      );

  @override
  Future<void> close() async {}
}
