import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:android_app/app.dart';
import 'package:android_app/features/providers.dart';

void main() {
  testWidgets('People Directory search and Add Person dialog validation', (WidgetTester tester) async {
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

    // Navigate to People screen via bottom navigation
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pumpAndSettle();

    expect(find.text('Khata Directory'), findsOneWidget);
    expect(find.text('Ramesh Patel'), findsOneWidget);
    expect(find.text('Suresh Sharma'), findsOneWidget);

    // Search for Ramesh
    await tester.enterText(find.byType(TextField).first, 'Ramesh');
    await tester.pumpAndSettle();

    expect(find.text('Ramesh Patel'), findsOneWidget);
    expect(find.text('Suresh Sharma'), findsNothing);

    // Clear search
    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();

    // Open Add Person Dialog
    await tester.tap(find.byKey(const Key('add_person_fab')));
    await tester.pumpAndSettle();

    expect(find.text('Add New Contact'), findsOneWidget);

    // Enter invalid phone
    final textFields = find.byType(TextFormField);
    await tester.enterText(textFields.at(0), 'Anand Kumar');
    await tester.enterText(textFields.at(1), '12345'); // invalid Indian phone
    await tester.pumpAndSettle();

    // Tap Save
    await tester.tap(find.text('Add person').last);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid 10-digit Indian mobile number starting with 6-9'), findsOneWidget);

    // Enter valid phone
    await tester.enterText(textFields.at(1), '9876501234');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add person').last);
    await tester.pumpAndSettle();

    // Verify Anand Kumar was added to directory
    expect(find.text('Anand Kumar'), findsOneWidget);
  });

  testWidgets('Settings screen language switcher and theme mode update', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const ChaiLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Settings
    await tester.tap(find.byIcon(Icons.settings_outlined).last);
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsAtLeastNWidgets(1));

    // Switch to Dark theme
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.dark);

    // Switch to Light theme
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeProvider), ThemeMode.light);

    // Switch to Hindi language
    await tester.tap(find.text('हिन्दी (Hindi)'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider), const Locale('hi'));
  });
}
