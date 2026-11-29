import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('L10n ARB files key parity across en, hi, and gu', () {
    final enFile = File('lib/l10n/app_en.arb');
    final hiFile = File('lib/l10n/app_hi.arb');
    final guFile = File('lib/l10n/app_gu.arb');

    expect(enFile.existsSync(), isTrue, reason: 'app_en.arb should exist');
    expect(hiFile.existsSync(), isTrue, reason: 'app_hi.arb should exist');
    expect(guFile.existsSync(), isTrue, reason: 'app_gu.arb should exist');

    final enMap = jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;
    final hiMap = jsonDecode(hiFile.readAsStringSync()) as Map<String, dynamic>;
    final guMap = jsonDecode(guFile.readAsStringSync()) as Map<String, dynamic>;

    final enKeys = enMap.keys.where((k) => !k.startsWith('@')).toSet();
    final hiKeys = hiMap.keys.where((k) => !k.startsWith('@')).toSet();
    final guKeys = guMap.keys.where((k) => !k.startsWith('@')).toSet();

    expect(enKeys.isNotEmpty, isTrue);

    final missingInHi = enKeys.difference(hiKeys);
    final missingInGu = enKeys.difference(guKeys);
    final extraInHi = hiKeys.difference(enKeys);
    final extraInGu = guKeys.difference(enKeys);

    expect(missingInHi, isEmpty, reason: 'Keys missing in Hindi: $missingInHi');
    expect(missingInGu, isEmpty, reason: 'Keys missing in Gujarati: $missingInGu');
    expect(extraInHi, isEmpty, reason: 'Extra keys in Hindi: $extraInHi');
    expect(extraInGu, isEmpty, reason: 'Extra keys in Gujarati: $extraInGu');
  });
}
