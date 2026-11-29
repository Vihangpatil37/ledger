import 'package:flutter/material.dart';

/// Heritage Khata Theme palette and theme configuration.
///
/// Ported from src/app/globals.css:
/// - Light: paper #f8f6f0, surface #ffffff, ink #1e1b18, rule #e5e0d4,
///          debit #b93826, credit #246645, focus #3b5bdb, whatsapp #128c7e
/// - Dark:  paper #121110, surface #1c1a17, ink #f5f2eb, rule #2d2a25,
///          debit #f87171, credit #34d399, focus #818cf8, whatsapp #25d366
@immutable
class KhataColors extends ThemeExtension<KhataColors> {
  final Color paper;
  final Color surface;
  final Color ink;
  final Color rule;
  final Color debit;
  final Color credit;
  final Color focus;
  final Color whatsapp;
  final Color debitLight;
  final Color creditLight;
  final Color focusLight;

  const KhataColors({
    required this.paper,
    required this.surface,
    required this.ink,
    required this.rule,
    required this.debit,
    required this.credit,
    required this.focus,
    required this.whatsapp,
    required this.debitLight,
    required this.creditLight,
    required this.focusLight,
  });

  static const KhataColors light = KhataColors(
    paper: Color(0xFFF8F6F0),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF1E1B18),
    rule: Color(0xFFE5E0D4),
    debit: Color(0xFFB93826),
    credit: Color(0xFF246645),
    focus: Color(0xFF3B5BDB),
    whatsapp: Color(0xFF128C7E),
    debitLight: Color(0xFFFDF0ED),
    creditLight: Color(0xFFEDF7F1),
    focusLight: Color(0xFFEDF2FE),
  );

  static const KhataColors dark = KhataColors(
    paper: Color(0xFF121110),
    surface: Color(0xFF1C1A17),
    ink: Color(0xFFF5F2EB),
    rule: Color(0xFF2D2A25),
    debit: Color(0xFFF87171),
    credit: Color(0xFF34D399),
    focus: Color(0xFF818CF8),
    whatsapp: Color(0xFF25D366),
    debitLight: Color(0xFF2D1614),
    creditLight: Color(0xFF12281E),
    focusLight: Color(0xFF1A1C36),
  );

  @override
  KhataColors copyWith({
    Color? paper,
    Color? surface,
    Color? ink,
    Color? rule,
    Color? debit,
    Color? credit,
    Color? focus,
    Color? whatsapp,
    Color? debitLight,
    Color? creditLight,
    Color? focusLight,
  }) {
    return KhataColors(
      paper: paper ?? this.paper,
      surface: surface ?? this.surface,
      ink: ink ?? this.ink,
      rule: rule ?? this.rule,
      debit: debit ?? this.debit,
      credit: credit ?? this.credit,
      focus: focus ?? this.focus,
      whatsapp: whatsapp ?? this.whatsapp,
      debitLight: debitLight ?? this.debitLight,
      creditLight: creditLight ?? this.creditLight,
      focusLight: focusLight ?? this.focusLight,
    );
  }

  @override
  KhataColors lerp(ThemeExtension<KhataColors>? other, double t) {
    if (other is! KhataColors) return this;
    return KhataColors(
      paper: Color.lerp(paper, other.paper, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      debit: Color.lerp(debit, other.debit, t)!,
      credit: Color.lerp(credit, other.credit, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      whatsapp: Color.lerp(whatsapp, other.whatsapp, t)!,
      debitLight: Color.lerp(debitLight, other.debitLight, t)!,
      creditLight: Color.lerp(creditLight, other.creditLight, t)!,
      focusLight: Color.lerp(focusLight, other.focusLight, t)!,
    );
  }
}

class KhataTheme {
  static ThemeData get lightTheme {
    const khata = KhataColors.light;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: khata.paper,
      colorScheme: ColorScheme.light(
        surface: khata.surface,
        onSurface: khata.ink,
        primary: khata.ink,
        onPrimary: khata.paper,
        secondary: khata.focus,
        error: khata.debit,
        outline: khata.rule,
      ),
      dividerColor: khata.rule,
      extensions: const [khata],
      appBarTheme: AppBarTheme(
        backgroundColor: khata.paper,
        foregroundColor: khata.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: khata.ink),
      ),
      cardTheme: CardThemeData(
        color: khata.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: khata.rule),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    const khata = KhataColors.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: khata.paper,
      colorScheme: ColorScheme.dark(
        surface: khata.surface,
        onSurface: khata.ink,
        primary: khata.ink,
        onPrimary: khata.paper,
        secondary: khata.focus,
        error: khata.debit,
        outline: khata.rule,
      ),
      dividerColor: khata.rule,
      extensions: const [khata],
      appBarTheme: AppBarTheme(
        backgroundColor: khata.paper,
        foregroundColor: khata.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: khata.ink),
      ),
      cardTheme: CardThemeData(
        color: khata.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: khata.rule),
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
