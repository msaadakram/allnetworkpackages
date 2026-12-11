import 'package:allnetworkpackages/home_screen.dart';
import 'package:allnetworkpackages/main.dart';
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
  testWidgets('opens the native flow from splash to packages', (tester) async {
    final repository = FakePackageRepository();

    await tester.pumpWidget(AllNetworkPackagesApp(repository: repository));
    await tester.pump();
    expect(find.text('LOADING'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Jazz'), findsOneWidget);
    expect(find.bySemanticsLabel('Warid'), findsOneWidget);
    expect(find.bySemanticsLabel('PTCL'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Jazz'));
    await tester.pumpAndSettle();

    expect(find.text('Jazz Offers'), findsOneWidget);
    // Categories sit below the official-page button; scroll to them.
    await tester.scrollUntilVisible(
      find.text('Call/Hybrid Offers'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Call/Hybrid Offers'), findsOneWidget);

    await tester.tap(find.text('Call/Hybrid Offers'));
    await tester.pumpAndSettle();

    expect(find.text('Jazz Call/Hybrid Offers'), findsOneWidget);
    expect(find.text('Daily Test Bundle'), findsOneWidget);
  });

  testWidgets('searches package names and activation codes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(repository: FakePackageRepository())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Jazz'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Call/Hybrid Offers'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Call/Hybrid Offers'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'daily test bundle');
    await tester.pumpAndSettle();
    expect(find.text('Daily Test Bundle'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '*321*');
    await tester.pumpAndSettle();
    expect(find.text('Weekly Test Bundle'), findsOneWidget);
    expect(find.text('Daily Test Bundle'), findsNothing);
  });

  test('formats native package values', () {
    const package = NetworkPackage(
      id: 1,
      name: 'Test',
      onNet: null,
      offNet: null,
      sms: null,
      data: '2500',
      validity: '0.5',
      price: '10',
      sendCode: null,
      activateCode: '*123#',
      deactivateCode: null,
      detail: null,
      picture: null,
      offerId: 1,
      networkId: 1,
    );

    expect(package.validityDisplay, '50 Hour');
    expect(package.dataDisplay, '2.5 GB');
    expect(package.matchesQuery('*123'), isTrue);
    expect(package.volumeSummary, 'MBs: 2500');
  });

  test('adds favorites only once', () async {
    final repository = FakePackageRepository();
    final package = repository.packages.first;

    expect(await repository.addFavorite(package), isTrue);
    expect(await repository.addFavorite(package), isFalse);
    expect((await repository.getFavorites(1)).length, 1);
  });
}

class FakePackageRepository implements PackageRepository {
  final packages = <NetworkPackage>[
    const NetworkPackage(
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
      picture: 'jazzlogo',
      offerId: 1,
      networkId: 1,
    ),
    const NetworkPackage(
      id: 2,
      name: 'Weekly Test Bundle',
      onNet: null,
      offNet: null,
      sms: null,
      data: '1000',
      validity: '7',
      price: '60',
      sendCode: null,
      activateCode: '*321*',
      deactivateCode: null,
      detail: 'Weekly package details.',
      picture: 'jazzlogo',
      offerId: 1,
      networkId: 1,
    ),
  ];

  final favorites = <NetworkPackage>[];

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
    return packages;
  }

  @override
  Future<List<NetworkPackage>> getFavorites(int networkId) async {
    return List.unmodifiable(favorites);
  }

  @override
  Future<bool> isFavorite(NetworkPackage package) async {
    return favorites.any((favorite) => favorite.name == package.name);
  }

  @override
  Future<bool> addFavorite(NetworkPackage package) async {
    if (await isFavorite(package)) return false;
    favorites.add(package);
    return true;
  }

  @override
  Future<void> clearFavorites(int networkId) async {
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
