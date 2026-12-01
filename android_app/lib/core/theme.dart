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
  final Color warning;
  final Color debitLight;
  final Color creditLight;
  final Color focusLight;
  final Color warningLight;

  const KhataColors({
    required this.paper,
    required this.surface,
    required this.ink,
    required this.rule,
    required this.debit,
    required this.credit,
    required this.focus,
    required this.whatsapp,
    required this.warning,
    required this.debitLight,
    required this.creditLight,
    required this.focusLight,
    required this.warningLight,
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
    warning: Color(0xFFB45309),
    debitLight: Color(0xFFFDF0ED),
    creditLight: Color(0xFFEDF7F1),
    focusLight: Color(0xFFEDF2FE),
    warningLight: Color(0xFFFEF3C7),
  );

  static const KhataColors dark = KhataColors(
    paper: Color(0xFF121110),
    surface: Color(0xFF1C1A17),
    ink: Color(0xFFF5F2EB),
    rule: Color(0xFF2D2A25),
    debit: Color(0xFFF87171),
    credit: Color(0xFF34D399),
    focus: Color(0xFF818CF8),
    whatsapp: Color(0xFF15803D),
    warning: Color(0xFFFBBF24),
    debitLight: Color(0xFF2D1614),
    creditLight: Color(0xFF12281E),
    focusLight: Color(0xFF1A1C36),
    warningLight: Color(0xFF2D220B),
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
    Color? warning,
    Color? debitLight,
    Color? creditLight,
    Color? focusLight,
    Color? warningLight,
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
      warning: warning ?? this.warning,
      debitLight: debitLight ?? this.debitLight,
      creditLight: creditLight ?? this.creditLight,
      focusLight: focusLight ?? this.focusLight,
      warningLight: warningLight ?? this.warningLight,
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
      warning: Color.lerp(warning, other.warning, t)!,
      debitLight: Color.lerp(debitLight, other.debitLight, t)!,
      creditLight: Color.lerp(creditLight, other.creditLight, t)!,
      focusLight: Color.lerp(focusLight, other.focusLight, t)!,
      warningLight: Color.lerp(warningLight, other.warningLight, t)!,
    );
  }
}

class KhataTheme {
  static const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

  static ThemeData _buildTheme({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required KhataColors khata,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: khata.paper,
      colorScheme: colorScheme,
      dividerColor: khata.rule,
      dividerTheme: DividerThemeData(color: khata.rule, thickness: 1),
      extensions: [khata],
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
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: khata.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: khata.rule),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: khata.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: khata.focus, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: khata.ink,
          foregroundColor: khata.paper,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: khata.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }

  static ThemeData get lightTheme {
    const khata = KhataColors.light;
    return _buildTheme(
      brightness: Brightness.light,
      khata: khata,
      colorScheme: ColorScheme.light(
        surface: khata.surface,
        onSurface: khata.ink,
        primary: khata.ink,
        onPrimary: khata.paper,
        secondary: khata.focus,
        error: khata.debit,
        outline: khata.rule,
      ),
    );
  }

  static ThemeData get darkTheme {
    const khata = KhataColors.dark;
    return _buildTheme(
      brightness: Brightness.dark,
      khata: khata,
      colorScheme: ColorScheme.dark(
        surface: khata.surface,
        onSurface: khata.ink,
        primary: khata.ink,
        onPrimary: khata.paper,
        secondary: khata.focus,
        error: khata.debit,
        outline: khata.rule,
      ),
    );
  }
}
