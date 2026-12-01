import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:android_app/app.dart';
import 'package:android_app/features/people/contact_picker_service.dart';
import 'package:android_app/features/providers.dart';

class _FakeContactPickerService extends ContactPickerService {
  final ContactPickerResult result;
  _FakeContactPickerService(this.result);

  @override
  Future<ContactPickerResult> pickContact() async => result;
}

Future<void> _openAddPersonDialog(
  WidgetTester tester,
  ContactPickerResult result,
) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        contactPickerServiceProvider.overrideWithValue(
          _FakeContactPickerService(result),
        ),
      ],
      child: const ChaiLedgerApp(),
    ),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byIcon(Icons.people_outline));
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(const Key('add_person_fab')));
  await tester.pumpAndSettle();
}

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
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(container.read(localeProvider), const Locale('hi'));
    expect(container.read(profileProvider).language, 'hi');

    // Switch back to Phone default
    await tester.tap(find.text('फ़ोन की भाषा'));
    await tester.pumpAndSettle();
    expect(container.read(profileProvider).language, 'system');
  });

  testWidgets('Pick from contacts prefills normalized phone and saves contact', (WidgetTester tester) async {
    await _openAddPersonDialog(
      tester,
      const ContactPickerResult.picked(
        PickedContact(
          name: 'Vikram Mehta',
          phones: ['+91 98765-43210'],
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('pick_from_contacts_btn')));
    await tester.pumpAndSettle();

    final textFields = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(textFields.at(0)).controller?.text, 'Vikram Mehta');
    expect(tester.widget<TextFormField>(textFields.at(1)).controller?.text, '9876543210');

    await tester.tap(find.text('Add person').last);
    await tester.pumpAndSettle();

    expect(find.text('Vikram Mehta'), findsOneWidget);
  });

  testWidgets('Pick from contacts with 2 valid numbers opens Choose phone number dialog', (WidgetTester tester) async {
    await _openAddPersonDialog(
      tester,
      const ContactPickerResult.picked(
        PickedContact(
          name: 'Neha Joshi',
          phones: ['+91 98765 43210', '09123456789'],
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('pick_from_contacts_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Choose phone number'), findsOneWidget);
    final dialogFinder = find.byType(SimpleDialog);
    expect(
      find.descendant(of: dialogFinder, matching: find.text('+91 98765 43210')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialogFinder, matching: find.text('+91 91234 56789')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: dialogFinder, matching: find.text('+91 91234 56789')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose phone number'), findsNothing);
    final textFields = find.byType(TextFormField);
    expect(tester.widget<TextFormField>(textFields.at(0)).controller?.text, 'Neha Joshi');
    expect(tester.widget<TextFormField>(textFields.at(1)).controller?.text, '9123456789');
  });

  testWidgets('Pick from contacts permission denied shows SnackBar without closing dialog', (WidgetTester tester) async {
    await _openAddPersonDialog(
      tester,
      const ContactPickerResult.permissionDenied(),
    );

    await tester.tap(find.byKey(const Key('pick_from_contacts_btn')));
    await tester.pumpAndSettle();

    expect(
      find.text('Contacts permission denied. You can enter details manually.'),
      findsOneWidget,
    );
    expect(find.text('Add New Contact'), findsOneWidget);
  });

  testWidgets('WhatsApp button asks language first then opens WhatsApp in selected language', (WidgetTester tester) async {
    final launchedUrls = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (MethodCall call) async {
      if (call.method == 'canLaunch') return true;
      if (call.method == 'launch' || call.method == 'launchUrl') {
        final args = call.arguments as Map<dynamic, dynamic>;
        launchedUrls.add(args['url'] as String);
        return true;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: ChaiLedgerApp()));
    await tester.pumpAndSettle();

    // Open Ramesh Patel's detail page
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ramesh Patel').first);
    await tester.pumpAndSettle();

    // Tap Remind on WhatsApp
    await tester.tap(find.text('Remind on WhatsApp'));
    await tester.pumpAndSettle();

    // Language picker bottom sheet appears
    expect(find.text('Choose WhatsApp message language'), findsOneWidget);
    expect(find.byKey(const Key('wa_lang_en')), findsOneWidget);
    expect(find.byKey(const Key('wa_lang_hi')), findsOneWidget);
    expect(find.byKey(const Key('wa_lang_gu')), findsOneWidget);

    // Dismissing does NOT open WhatsApp
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(launchedUrls, isEmpty);

    // Tap Remind on WhatsApp again and pick Gujarati
    await tester.tap(find.text('Remind on WhatsApp'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('wa_lang_gu')));
    await tester.pumpAndSettle();

    expect(launchedUrls, hasLength(1));
    final decoded = Uri.decodeFull(launchedUrls.first);
    expect(decoded, startsWith('https://wa.me/919876543210?text='));
    expect(decoded, contains('નમસ્તે *Ramesh Patel* જી'));
  });
}
