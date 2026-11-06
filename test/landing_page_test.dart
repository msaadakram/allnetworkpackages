import 'package:allnetworkpackages/app_theme.dart';
import 'package:allnetworkpackages/landing_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('matches the production landing golden', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const NexoraLandingPage(),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('_visual_landing.png'),
    );
  });

  const viewports = [Size(320, 568), Size(390, 844), Size(768, 1024)];

  for (final viewport in viewports) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets(
        'renders at ${viewport.width.toInt()}x${viewport.height.toInt()} '
        'with ${textScale.toStringAsFixed(1)}x text',
        (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
                child: const NexoraLandingPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Define Your'), findsOneWidget);
          expect(find.text('Own Your World'), findsOneWidget);
          expect(find.text('Luxury Luxe Sneakers'), findsOneWidget);

          final favorite = tester.getTopLeft(find.byIcon(Icons.favorite));
          final productTitle = tester.getTopLeft(
            find.text('Luxury Luxe Sneakers'),
          );
          if (viewport.width >= 600) {
            expect(productTitle.dx, greaterThan(favorite.dx));
          } else {
            expect(productTitle.dy, greaterThan(favorite.dy));
          }

          // Traverse the complete page so every sliver is laid out, including
          // sections that are outside the viewport at the final scroll offset.
          final scrollable = find.byType(Scrollable).first;
          await tester.scrollUntilVisible(
            find.text('Stay in the Loop'),
            500,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Stay in the Loop'), findsOneWidget);

          await tester.scrollUntilVisible(
            find.text('Subscribe'),
            300,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Subscribe'), findsOneWidget);
        },
      );
    }
  }
}
