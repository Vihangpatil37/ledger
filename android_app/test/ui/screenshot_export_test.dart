import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:android_app/app.dart';
import 'package:android_app/core/theme.dart';
import 'package:android_app/data/app_database.dart';
import 'package:android_app/features/models/ui_models.dart';
import 'package:android_app/features/person_detail/settle_modal.dart';
import 'package:android_app/features/providers.dart';
import 'package:android_app/features/voice/voice_controller.dart';
import 'package:android_app/features/voice/voice_parser.dart';
import 'package:android_app/features/voice/voice_sheet.dart';
import 'package:android_app/l10n/app_localizations.dart';

class FakeVoiceController extends VoiceController {
  @override
  VoiceState build() {
    return const VoiceState(
      status: VoiceStatus.confirming,
      rawTranscript: 'Ramesh Patel ko 500 rupaye diye',
      durationSeconds: 4,
      parsedIntent: VoiceParsedIntent(
        type: EntryType.gave,
        amountPaise: 50000,
        personName: 'Ramesh Patel',
        note: 'Evening tea batch',
        confidence: 0.95,
        rawTranscript: 'Ramesh Patel ko 500 rupaye diye',
      ),
      selectedCustomer: PersonItem(
        id: 'p1',
        name: 'Ramesh Patel',
        phone: '9876543210',
        balancePaise: 150000,
      ),
    );
  }

  @override
  Future<void> startListening(BuildContext context) async {}
}

Future<void> loadFonts() async {
  // 1. Material Icons
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'D:\developer\flutter';
  final sep = Platform.pathSeparator;
  final iconFile = File(
    '$flutterRoot${sep}bin${sep}cache${sep}artifacts${sep}material_fonts${sep}materialicons-regular.otf',
  );
  if (iconFile.existsSync()) {
    final iconData = iconFile.readAsBytesSync();
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(Future.value(ByteData.view(iconData.buffer)));
    await iconLoader.load();
  }

  // 2. Load Segoe UI as Roboto & sans-serif (Windows only)
  final fontFile = File(r'C:\Windows\Fonts\segoeui.ttf');
  if (fontFile.existsSync()) {
    final fontData = fontFile.readAsBytesSync();
    for (final family in ['Roboto', 'sans-serif', 'Segoe UI']) {
      final loader = FontLoader(family);
      loader.addFont(Future.value(ByteData.view(fontData.buffer)));
      await loader.load();
    }
  }
}

Future<void> saveScreenshot(GlobalKey key, WidgetTester tester, String path) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      final file = File(path);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(byteData.buffer.asUint8List());
    }
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  testWidgets('Capture Chai Ledger App Screens', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2.0, 844 * 2.0);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final isCi = Platform.environment['CI'] == 'true';
    final sep = Platform.pathSeparator;
    final tempDir = isCi ? Directory.systemTemp.createTempSync('ledger_screenshots_') : null;
    if (tempDir != null) {
      addTearDown(() => tempDir.deleteSync(recursive: true));
    }
    final outDir = tempDir?.path ?? (Directory('screenshots').existsSync() ? 'screenshots' : Directory.systemTemp.path);
    const artifactDir = r'C:\Users\vihan\.gemini\antigravity\brain\bd0403ef-ee1f-4f3a-88c1-38d6c06f728f';

    final repaintKey = GlobalKey();
    final inMemoryDb = AppDatabase(NativeDatabase.memory());
    addTearDown(inMemoryDb.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(inMemoryDb),
          voiceControllerProvider.overrideWith(FakeVoiceController.new),
        ],
        child: RepaintBoundary(
          key: repaintKey,
          child: const ChaiLedgerApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Home Screen
    await saveScreenshot(repaintKey, tester, '$outDir${sep}01_home_screen.png');

    // 2. People Directory
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pumpAndSettle();
    await saveScreenshot(repaintKey, tester, '$outDir${sep}02_people_screen.png');

    // 3. Person Detail Screen (Ramesh Patel)
    await tester.tap(find.text('Ramesh Patel').first);
    await tester.pumpAndSettle();
    await saveScreenshot(repaintKey, tester, '$outDir${sep}03_person_detail_screen.png');

    // 4. Settle Modal
    await tester.tap(find.byIcon(Icons.check_circle_outline).first);
    await tester.pumpAndSettle();
    await saveScreenshot(repaintKey, tester, '$outDir${sep}04_settle_modal.png');

    // Dismiss Settle Modal
    Navigator.of(tester.element(find.byType(SettleModal))).pop();
    await tester.pumpAndSettle();

    // Go back to People using BackButton
    if (find.byType(BackButton).evaluate().isNotEmpty) {
      await tester.tap(find.byType(BackButton).first);
      await tester.pumpAndSettle();
    }

    // 5. Settings Screen
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await saveScreenshot(repaintKey, tester, '$outDir${sep}05_settings_screen.png');

    // 6. Voice Sheet
    // Show VoiceSheet directly on a dark backdrop
    final voiceRepaintKey = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('voice_scope'),
        overrides: [
          databaseProvider.overrideWithValue(inMemoryDb),
          voiceControllerProvider.overrideWith(FakeVoiceController.new),
        ],
        child: RepaintBoundary(
          key: voiceRepaintKey,
          child: MaterialApp(
            theme: KhataTheme.lightTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: const Scaffold(
              backgroundColor: Color(0x66000000),
              body: Align(
                alignment: Alignment.bottomCenter,
                child: VoiceSheet(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await saveScreenshot(voiceRepaintKey, tester, '$outDir${sep}06_voice_sheet.png');

    // Copy to artifact directory when running in the local dev environment
    if (!isCi && Directory(artifactDir).existsSync()) {
      final names = [
        'home_screen.png',
        'people_screen.png',
        'person_detail_screen.png',
        'settle_modal.png',
        'settings_screen.png',
        'voice_sheet.png',
      ];
      for (int i = 1; i <= 6; i++) {
        final name = '0${i}_${names[i - 1]}';
        final src = File('$outDir$sep$name');
        if (src.existsSync()) {
          src.copySync('$artifactDir$sep$name');
        }
      }
    }
  });
}
