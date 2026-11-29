import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:android_app/app.dart';

void main() {
  testWidgets('Responsive layout test at 360x640 logical dp', (WidgetTester tester) async {
    // Set viewport to mobile 360x640 logical dp
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: ChaiLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Mobile layout elements
    expect(find.byType(BottomAppBar), findsOneWidget);
    expect(find.byKey(const Key('mic_fab_mobile')), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // Verify Dashboard navigation icons are present
    expect(find.byIcon(Icons.dashboard), findsOneWidget);
    expect(find.byIcon(Icons.people_outline), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
    expect(find.descendant(of: find.byType(BottomAppBar), matching: find.byIcon(Icons.settings_outlined)), findsOneWidget);
  });

  testWidgets('Responsive layout test on wide screen (>600 dp width)', (WidgetTester tester) async {
    // Set viewport to tablet/desktop wide layout (800x600)
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: ChaiLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Wide layout elements
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byKey(const Key('mic_fab_rail')), findsOneWidget);
    expect(find.byType(BottomAppBar), findsNothing);
  });
}
