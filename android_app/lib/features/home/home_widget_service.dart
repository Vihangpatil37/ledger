import 'package:flutter/services.dart';

/// Syncs live ledger totals to the Android Home Screen AppWidget and handles widget quick-action launches.
class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('com.chailedger.app/widget');

  static Future<void> update({
    required String title,
    required String subtitle,
    required String youllGet,
    required String youllGive,
    required int overdueCount,
    required String youllGetLabel,
    required String youllGiveLabel,
    required String overdueLabel,
  }) async {
    try {
      await _channel.invokeMethod<void>('updateWidget', {
        'title': title,
        'subtitle': subtitle,
        'youllGet': youllGet,
        'youllGive': youllGive,
        'overdueCount': overdueCount,
        'youllGetLabel': youllGetLabel,
        'youllGiveLabel': youllGiveLabel,
        'overdueLabel': overdueLabel,
      });
    } on MissingPluginException {
      // Expected in unit/widget tests and non-Android hosts.
    } on PlatformException {
      // Ignore platform channel failures so widget sync never blocks UI flows.
    }
  }

  /// Registers a handler for warm/cold widget quick-action launches ('dashboard', 'add_entry', 'voice', 'people').
  static Future<void> initActionListener(void Function(String action) onAction) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onWidgetAction' && call.arguments is String) {
        onAction(call.arguments as String);
      }
    });

    try {
      final initial = await _channel.invokeMethod<String>('getInitialWidgetAction');
      if (initial != null && initial.isNotEmpty) {
        onAction(initial);
      }
    } on MissingPluginException {
      // Expected in tests and non-Android hosts.
    } on PlatformException {
      // Ignore platform channel failures.
    }
  }
}
