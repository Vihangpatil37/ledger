import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/domain/services/upi_service.dart';

void main() {
  group('UpiService', () {
    test('builds valid standard NPCI UPI URI with amount in rupees', () {
      final uri = UpiService.buildUpiUri(
        pa: 'shopkeeper@okaxis',
        pn: 'Chai Corner',
        amountPaise: 25050, // ₹250.50
        tn: 'Chai bill',
      );

      expect(uri, isNotNull);
      expect(uri, startsWith('upi://pay?'));
      expect(uri, contains('pa=shopkeeper%40okaxis'));
      expect(uri, contains('pn=Chai%20Corner'));
      expect(uri, contains('am=250.50'));
      expect(uri, contains('cu=INR'));
      expect(uri, contains('tn=Chai%20bill'));
    });

    test('builds UPI URI without optional amount and note', () {
      final uri = UpiService.buildUpiUri(
        pa: 'merchant@upi',
        pn: 'Ramesh',
      );

      expect(uri, isNotNull);
      expect(uri, contains('pa=merchant%40upi'));
      expect(uri, contains('pn=Ramesh'));
      expect(uri, contains('cu=INR'));
      expect(uri, isNot(contains('am=')));
      expect(uri, isNot(contains('tn=')));
    });

    test('rejects invalid UPI ID / VPA formats', () {
      expect(UpiService.buildUpiUri(pa: 'invalid-vpa', pn: 'Shop'), isNull);
      expect(UpiService.buildUpiUri(pa: '@bank', pn: 'Shop'), isNull);
      expect(UpiService.buildUpiUri(pa: 'user@', pn: 'Shop'), isNull);
      expect(UpiService.buildUpiUri(pa: 'user @upi', pn: 'Shop'), isNull);
      expect(UpiService.buildUpiUri(pa: '', pn: 'Shop'), isNull);
    });

    test('truncates transaction note exceeding 50 characters', () {
      final longNote = 'A' * 60;
      final uri = UpiService.buildUpiUri(
        pa: 'owner@upi',
        pn: 'Shop',
        tn: longNote,
      );

      expect(uri, isNotNull);
      final parsed = Uri.parse(uri!);
      final noteParam = parsed.queryParameters['tn'];
      expect(noteParam, isNotNull);
      expect(noteParam!.length, equals(50));
    });

    test('buildUpiUriObject returns valid Uri', () {
      final uriObj = UpiService.buildUpiUriObject(
        pa: 'user@okhdfcbank',
        pn: 'Test Merchant',
        amountPaise: 10000,
      );

      expect(uriObj, isNotNull);
      expect(uriObj!.scheme, equals('upi'));
      expect(uriObj.host, equals('pay'));
      expect(uriObj.queryParameters['am'], equals('100.00'));
    });
  });
}
