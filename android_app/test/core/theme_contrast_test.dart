import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_app/core/theme.dart';

double _channelLuminance(int channel) {
  final c = channel / 255.0;
  return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _channelLuminance((color.r * 255.0).round());
  final g = _channelLuminance((color.g * 255.0).round());
  final b = _channelLuminance((color.b * 255.0).round());
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  void verifyPalette(String mode, KhataColors c) {
    test('$mode mode meets WCAG AA contrast (>= 4.5:1) for all semantic pairs', () {
      expect(_contrastRatio(Colors.white, c.whatsapp), greaterThanOrEqualTo(4.5), reason: 'white on whatsapp');
      expect(_contrastRatio(c.focus, c.paper), greaterThanOrEqualTo(4.5), reason: 'focus on paper');
      expect(_contrastRatio(c.warning, c.warningLight), greaterThanOrEqualTo(4.5), reason: 'warning on warningLight');
      expect(_contrastRatio(c.debit, c.debitLight), greaterThanOrEqualTo(4.5), reason: 'debit on debitLight');
      expect(_contrastRatio(c.credit, c.creditLight), greaterThanOrEqualTo(4.5), reason: 'credit on creditLight');
      expect(_contrastRatio(c.ink, c.surface), greaterThanOrEqualTo(4.5), reason: 'ink on surface');
      expect(_contrastRatio(c.ink, c.paper), greaterThanOrEqualTo(4.5), reason: 'ink on paper');
    });
  }

  verifyPalette('Light', KhataColors.light);
  verifyPalette('Dark', KhataColors.dark);
}
