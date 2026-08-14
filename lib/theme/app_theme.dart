import 'package:flutter/material.dart';

import '../l10n/strings.dart';

/// Design tokens taken verbatim from the supplied UI kit (commetie.png).
/// Nothing in this app hardcodes a colour — everything reads from here.
class AppColors {
  static const primary = Color(0xFF6130A9);
  static const secondary = Color(0xFF282828);
  static const light = Color(0xFFF2EEFF);
  static const text = Color(0xFF797979);
  static const white = Color(0xFFFFFFFF);
  static const support = Color(0xFFFAE20B);

  /// Ledger states. The kit had no concept of these — added so a payment
  /// grid can be read at a glance, tuned to sit with the purple.
  static const paid = Color(0xFF16A34A);
  static const claimed = Color(0xFFE0A800);
  static const pending = Color(0xFF9E9E9E);
  static const late = Color(0xFFDC2626);

  static const primarySoft = Color(0xFFEDE4FB);
  static const divider = Color(0xFFEDEAF5);
}

/// Mulish ships as a variable font, so `fontWeight` alone does not move the
/// weight axis — every style also sets the matching `wght` variation.
class AppText {
  /// Urdu renders in Noto Nastaliq, which needs more leading than Mulish
  /// or the descenders of one line collide with the next.
  static TextStyle mulish(
    double size,
    FontWeight weight, {
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    final urdu = Lang.isUrdu.value;
    return TextStyle(
      fontFamily: urdu ? 'NotoNastaliqUrdu' : 'Mulish',
      fontSize: urdu ? size * 0.92 : size,
      fontWeight: weight,
      fontVariations:
          urdu ? null : [FontVariation('wght', weight.value.toDouble())],
      color: color ?? AppColors.secondary,
      height: urdu ? (height ?? 1.3) * 1.55 : height,
      letterSpacing: urdu ? null : letterSpacing,
    );
  }

  static TextStyle h1([Color? c]) => mulish(26, FontWeight.w700, color: c);
  static TextStyle h2([Color? c]) => mulish(20, FontWeight.w700, color: c);
  static TextStyle h3([Color? c]) => mulish(16, FontWeight.w700, color: c);
  static TextStyle body([Color? c]) =>
      mulish(14, FontWeight.w400, color: c ?? AppColors.text, height: 1.45);
  static TextStyle bodyMed([Color? c]) => mulish(14, FontWeight.w500, color: c);
  static TextStyle small([Color? c]) =>
      mulish(12, FontWeight.w400, color: c ?? AppColors.text);
  static TextStyle smallMed([Color? c]) => mulish(12, FontWeight.w500, color: c);
  static TextStyle tiny([Color? c]) =>
      mulish(10, FontWeight.w600, color: c ?? AppColors.text);
  static TextStyle button() => mulish(15, FontWeight.w700, color: AppColors.white);

  /// Mulish has no Urdu glyphs — Urdu falls back to Noto Nastaliq.
  static String familyFor(bool urdu) => urdu ? 'NotoNastaliqUrdu' : 'Mulish';
}

class AppTheme {
  static ThemeData build() {
    final base = ThemeData(useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.support,
        surface: AppColors.white,
        error: AppColors.late,
      ),
      textTheme: base.textTheme.apply(fontFamily: 'Mulish'),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.light,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.secondary),
        titleTextStyle: AppText.h3(),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.primary.withValues(alpha: .45),
          disabledForegroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          textStyle: AppText.button(),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size.fromHeight(52),
          side: const BorderSide(color: AppColors.primary, width: 1.4),
          textStyle: AppText.mulish(15, FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          textStyle: AppText.mulish(14, FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: AppText.body(),
        labelStyle: AppText.bodyMed(AppColors.text),
        border: _fieldBorder(AppColors.divider),
        enabledBorder: _fieldBorder(AppColors.divider),
        focusedBorder: _fieldBorder(AppColors.primary, width: 1.5),
        errorBorder: _fieldBorder(AppColors.late),
        focusedErrorBorder: _fieldBorder(AppColors.late, width: 1.5),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.secondary,
        contentTextStyle: AppText.bodyMed(AppColors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.text,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }

  static OutlineInputBorder _fieldBorder(Color c, {double width = 1}) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: width),
      );

  /// White card on the lavender ground — the kit's core surface.
  static BoxDecoration card({Color? color, double radius = 16}) => BoxDecoration(
        color: color ?? AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F6130A9),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      );

  /// The kit's featured gradient tile (home hero, category cards).
  static BoxDecoration gradientCard({double radius = 18}) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7A44C7), AppColors.primary],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x336130A9),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      );
}
