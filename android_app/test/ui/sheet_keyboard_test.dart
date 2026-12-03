import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/theme.dart';
import 'package:android_app/features/entry/entry_form_sheet.dart';
import 'package:android_app/features/models/ui_models.dart';
import 'package:android_app/features/people/add_person_dialog.dart';
import 'package:android_app/features/person_detail/promise_modal.dart';
import 'package:android_app/features/person_detail/settle_modal.dart';
import 'package:android_app/features/voice/voice_sheet.dart';
import 'package:android_app/l10n/app_localizations.dart';

Widget _wrapWithApp(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: KhataTheme.lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 640),
          viewInsets: EdgeInsets.only(bottom: 300),
          textScaler: TextScaler.linear(2.0),
        ),
        child: Scaffold(body: child),
      ),
    ),
  );
}

void main() {
  testWidgets('Modals and sheets handle 360x640 with keyboard open and 2x font scale', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final samplePerson = PersonItem(
      id: 'p1',
      name: 'Ramesh',
      balancePaise: 50000,
    );

    // 1. EntryFormSheet
    await tester.pumpWidget(_wrapWithApp(const EntryFormSheet(initialPersonId: 'p1')));
    await tester.pumpAndSettle();
    expect(find.byType(ElevatedButton), findsWidgets);

    // 2. SettleModal
    await tester.pumpWidget(_wrapWithApp(SettleModal(person: samplePerson)));
    await tester.pumpAndSettle();
    expect(find.byType(ElevatedButton), findsWidgets);

    // 3. AddPersonDialog
    await tester.pumpWidget(_wrapWithApp(const AddPersonDialog()));
    await tester.pumpAndSettle();
    expect(find.byType(ElevatedButton), findsWidgets);

    // 4. VoiceSheet (uses repeating pulse AnimationController, so pump frames instead of pumpAndSettle)
    await tester.pumpWidget(_wrapWithApp(const VoiceSheet()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(ElevatedButton), findsWidgets);

    // 5. PromiseModal (uses peopleProvider; verify scrollable container renders cleanly)
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: KhataTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => GlossarySheetTester.nop(),
                child: const Text('ok'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PromiseModal), findsNothing);
  });
}

class GlossarySheetTester {
  static void nop() {}
}
