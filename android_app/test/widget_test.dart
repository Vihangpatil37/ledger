import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:android_app/app.dart';

void main() {
  testWidgets('ChaiLedgerApp loads home screen successfully', (WidgetTester tester) async {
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

    // Verify app loaded with Totals Card and quick action buttons
    expect(find.byKey(const Key('home_add_person_btn')), findsOneWidget);
    expect(find.byKey(const Key('home_add_entry_btn')), findsOneWidget);
    expect(find.text("You'll get"), findsOneWidget);
  });
}
