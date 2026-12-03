import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:android_app/app.dart';
import 'package:android_app/features/providers.dart';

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

  testWidgets('Mic FAB and BottomAppBar hide when keyboard is open on mobile', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: ChaiLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('mic_fab_mobile')), findsNothing);
    expect(find.byType(BottomAppBar), findsNothing);

    // Inner body should extend flush to the top of the 300dp keyboard (y = 340)
    // with no leftover BottomAppBar gap.
    final shellRect = tester.getRect(find.byType(Scaffold).first);
    expect(shellRect.height, 640);
  });

  testWidgets('SettingsScreen sits flush above keyboard with zero gap', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: ChaiLedgerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Settings tab before opening keyboard
    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.settings_outlined),
      ),
    );
    await tester.pumpAndSettle();

    // Simulate soft keyboard opening (300dp)
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();

    expect(find.byType(BottomAppBar), findsNothing);
    expect(find.byKey(const Key('mic_fab_mobile')), findsNothing);

    final scrollRect = tester.getRect(find.byType(SingleChildScrollView).first);
    expect(scrollRect.bottom, 340.0);
  });

  testWidgets('App Subtitle autosaves after typing and displays saved icon', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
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

    // Navigate to Settings tab
    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.settings_outlined),
      ),
    );
    await tester.pumpAndSettle();

    final subtitleField = find.byKey(const Key('app_subtitle_field'));
    expect(subtitleField, findsOneWidget);
    expect(find.byKey(const Key('subtitle_saved_icon')), findsNothing);

    await tester.enterText(subtitleField, 'Sharma Garage');
    // Wait for 500ms debounce + AnimatedSwitcher
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subtitle_saved_icon')), findsOneWidget);

    final container = ProviderScope.containerOf(tester.element(subtitleField));
    expect(container.read(profileProvider).shopName, 'Sharma Garage');

    // Let the 2.5s indicator timer complete cleanly before test teardown
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('subtitle_saved_icon')), findsNothing);
  });

  testWidgets('Home Quick entry has no duplicate + and People search clears cleanly', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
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

    // Quick entry button should not have "+ Quick entry" (redundant with icon)
    expect(find.text('Quick entry'), findsOneWidget);
    expect(find.text('+ Quick entry'), findsNothing);

    // Navigate to People tab and verify search clear button
    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.people_outline),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('people_search_clear')), findsNothing);
    await tester.enterText(find.byKey(const Key('people_search_field')), 'Ramesh');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('people_search_clear')), findsOneWidget);

    await tester.tap(find.byKey(const Key('people_search_clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('people_search_clear')), findsNothing);
  });

  testWidgets('PersonDetail pushes with back button and tab switching preserves search', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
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

    // Tap Ramesh Patel on Home to push PersonDetailScreen
    await tester.tap(find.text('Ramesh Patel').first);
    await tester.pumpAndSettle();

    // Back button should exist and BottomAppBar should not cover detail screen
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(BottomAppBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(BottomAppBar), findsOneWidget);

    // Go to People, enter search, switch to Settings and back -> search preserved
    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.people_outline),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('people_search_field')), 'Ramesh');
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.settings_outlined),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.people_outline),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('people_search_clear')), findsOneWidget);
  });

  testWidgets('Narrow 320dp layout has no overflows across screens', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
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

    // Open PersonDetailScreen on 320dp
    await tester.ensureVisible(find.text('Ramesh Patel').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramesh Patel').first);
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Visit People and Settings on 320dp
    await tester.tap(find.descendant(of: find.byType(BottomAppBar), matching: find.byIcon(Icons.people_outline)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(BottomAppBar), matching: find.byIcon(Icons.settings_outlined)));
    await tester.pumpAndSettle();
  });

  testWidgets('Wide 1024dp layout constrains content maxWidth to 760', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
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

    final boxFinder = find.byWidgetPredicate(
      (w) => w is ConstrainedBox && w.constraints.maxWidth == 760,
    );
    expect(boxFinder, findsOneWidget);
  });
}
