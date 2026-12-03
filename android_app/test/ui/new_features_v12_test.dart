import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/app.dart';
import 'package:android_app/features/entry/entry_form_sheet.dart';
import 'package:android_app/features/providers.dart';
import 'package:android_app/l10n/app_localizations.dart';

void main() {
  testWidgets('EntryFormSheet inline calculator evaluates expression and selects payment mode',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => EntryFormSheet.show(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('entry_amount_field')), '120+80*2');
    await tester.pump();
    expect(find.byKey(const Key('entry_calc_preview')), findsOneWidget);
    expect(find.textContaining('280.00'), findsOneWidget);

    await tester.tap(find.byKey(const Key('calc_op_equals')));
    await tester.pump();
    final amountField = tester.widget<TextField>(find.byKey(const Key('entry_amount_field')));
    expect(amountField.controller?.text, '280.00');

    await tester.tap(find.byKey(const Key('payment_mode_UPI')));
    await tester.pump();
    final chip = tester.widget<ChoiceChip>(find.byKey(const Key('payment_mode_UPI')));
    expect(chip.selected, isTrue);
  });

  testWidgets('BookSwitcherSheet creates isolated book and Settings toggles screenshot block',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: ChaiLedgerApp()));
    await tester.pumpAndSettle();

    // Open Book Switcher and create "Shop" book
    await tester.tap(find.byKey(const Key('book_switcher_pill')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_new_book_btn')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('new_book_name_field')), 'Shop');
    await tester.tap(find.byKey(const Key('confirm_create_book')));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('book_switcher_pill'))),
    );
    expect(container.read(booksProvider).any((b) => b.name == 'Shop'), isTrue);
    expect(container.read(peopleProvider), isEmpty);

    // Navigate to Settings and toggle screenshot protection
    await tester.tap(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.byIcon(Icons.settings_outlined),
      ),
    );
    await tester.pumpAndSettle();

    final switchFinder = find.byKey(const Key('block_screenshots_switch'));
    await tester.ensureVisible(switchFinder);
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(container.read(profileProvider).blockScreenshots, isTrue);
  });
}
