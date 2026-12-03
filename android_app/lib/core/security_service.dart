import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android security channel for FLAG_SECURE (blocking screenshots & recents preview).
class SecurityService {
  SecurityService._();

  static const MethodChannel _channel = MethodChannel('com.chailedger.app/security');

  static Future<void> setSecureScreen(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('setSecureScreen', {'enabled': enabled});
    } catch (e) {
      debugPrint('SecurityService.setSecureScreen error: $e');
    }
  }
}
