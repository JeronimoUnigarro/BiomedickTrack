import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens del MVP v0.2 ("Color, materiales y movimiento").
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.card,
    required this.ink,
    required this.text2,
    required this.tint,
    required this.tintText,
    required this.tintSoft,
    required this.divider,
    required this.field,
    required this.urgent,
    required this.urgentSoft,
    required this.warning,
    required this.warningSoft,
    required this.success,
    required this.successSoft,
    required this.info,
    required this.infoSoft,
    required this.neutralSoft,
    required this.blobA,
    required this.blobB,
  });

  final Color background;
  final Color card;
  final Color ink;
  final Color text2;
  final Color tint;
  final Color tintText;
  final Color tintSoft;
  final Color divider;
  final Color field;
  final Color urgent;
  final Color urgentSoft;
  final Color warning;
  final Color warningSoft;
  final Color success;
  final Color successSoft;
  final Color info;
  final Color infoSoft;
  final Color neutralSoft;
  final Color blobA;
  final Color blobB;

  static const primaryGradient = LinearGradient(
    colors: [Color(0xFF19C2B8), Color(0xFF2F6FED)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const splashGradient = LinearGradient(
    colors: [Color(0xFF19C2B8), Color(0xFF2F6FED), Color(0xFF6A46F0)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const light = AppColors(
    background: Color(0xFFF2F5F8),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF0B1B2B),
    text2: Color(0xFF5B6B7C),
    tint: Color(0xFF0B9C96),
    tintText: Color(0xFF077A75),
    tintSoft: Color(0xFFD6F1EE),
    divider: Color(0xFFE6EBF0),
    field: Color(0xFFE4E9EE),
    urgent: Color(0xFFD92D20),
    urgentSoft: Color(0xFFFDE8E7),
    warning: Color(0xFF9A6100),
    warningSoft: Color(0xFFFFF1D6),
    success: Color(0xFF0E7A4B),
    successSoft: Color(0xFFE2F5EA),
    info: Color(0xFF1D5BD8),
    infoSoft: Color(0xFFE4EDFD),
    neutralSoft: Color(0xFFEDF0F3),
    blobA: Color(0x5519C2B8),
    blobB: Color(0x402F6FED),
  );

  static const dark = AppColors(
    background: Color(0xFF07090C),
    card: Color(0xFF141A21),
    ink: Color(0xFFF2F5F8),
    text2: Color(0xFF98A6B5),
    tint: Color(0xFF5FE3D9),
    tintText: Color(0xFF5FE3D9),
    tintSoft: Color(0xFF15332F),
    divider: Color(0xFF232B34),
    field: Color(0xFF1C232B),
    urgent: Color(0xFFFF5A5F),
    urgentSoft: Color(0xFF3A1A1C),
    warning: Color(0xFFF5B83D),
    warningSoft: Color(0xFF33280F),
    success: Color(0xFF3DD68C),
    successSoft: Color(0xFF11301F),
    info: Color(0xFF7AA7FF),
    infoSoft: Color(0xFF16233D),
    neutralSoft: Color(0xFF1C232B),
    blobA: Color(0x3019C2B8),
    blobB: Color(0x262F6FED),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      t < 0.5 ? this : (other as AppColors? ?? this);
}

extension AppColorsX on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
  TextTheme get t => Theme.of(this).textTheme;
}

class AppRadius {
  static const chip = 8.0;
  static const field = 12.0;
  static const card = 16.0;
  static const fab = 20.0;
  static const sheet = 28.0;
}

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? AppColors.light : AppColors.dark;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B9C96),
      brightness: brightness,
      primary: c.tint,
      surface: c.card,
      error: c.urgent,
    ),
    scaffoldBackgroundColor: c.background,
  );

  final inter = base.textTheme;
  const tabular = [FontFeature.tabularFigures()];
  final sized = inter.copyWith(
    displaySmall: inter.displaySmall?.copyWith(
        fontSize: 36, height: 44 / 36, fontWeight: FontWeight.w800,
        color: c.ink, letterSpacing: -0.8, fontFeatures: tabular),
    headlineLarge: inter.headlineLarge?.copyWith(
        fontSize: 34, height: 40 / 34, fontWeight: FontWeight.w800,
        color: c.ink, letterSpacing: -0.8),
    headlineMedium: inter.headlineMedium?.copyWith(
        fontSize: 28, height: 36 / 28, fontWeight: FontWeight.w800,
        color: c.ink, letterSpacing: -0.5),
    headlineSmall: inter.headlineSmall?.copyWith(
        fontSize: 24, height: 32 / 24, fontWeight: FontWeight.w700,
        color: c.ink, letterSpacing: -0.3),
    titleLarge: inter.titleLarge?.copyWith(
        fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w700,
        color: c.ink),
    titleMedium: inter.titleMedium?.copyWith(
        fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w700,
        color: c.ink),
    bodyLarge: inter.bodyLarge?.copyWith(
        fontSize: 16, height: 24 / 16, color: c.ink),
    bodyMedium: inter.bodyMedium?.copyWith(
        fontSize: 14, height: 20 / 14, color: c.text2, fontFeatures: tabular),
    bodySmall: inter.bodySmall?.copyWith(
        fontSize: 12, height: 16 / 12, color: c.text2),
    labelLarge: inter.labelLarge?.copyWith(
        fontSize: 14, height: 20 / 14, fontWeight: FontWeight.w700,
        color: c.ink),
    labelMedium: inter.labelMedium?.copyWith(
        fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w700,
        color: c.ink),
  );
  // Inter vía google_fonts, aplicada estilo por estilo.
  TextStyle? i(TextStyle? s) => s == null ? null : GoogleFonts.inter(textStyle: s);
  final text = sized.copyWith(
    displayLarge: i(sized.displayLarge),
    displayMedium: i(sized.displayMedium),
    displaySmall: i(sized.displaySmall),
    headlineLarge: i(sized.headlineLarge),
    headlineMedium: i(sized.headlineMedium),
    headlineSmall: i(sized.headlineSmall),
    titleLarge: i(sized.titleLarge),
    titleMedium: i(sized.titleMedium),
    titleSmall: i(sized.titleSmall),
    bodyLarge: i(sized.bodyLarge),
    bodyMedium: i(sized.bodyMedium),
    bodySmall: i(sized.bodySmall),
    labelLarge: i(sized.labelLarge),
    labelMedium: i(sized.labelMedium),
    labelSmall: i(sized.labelSmall),
  );

  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.field),
    borderSide: BorderSide(color: c.divider),
  );

  return base.copyWith(
    textTheme: text,
    extensions: [c],
    dividerColor: c.divider,
    dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: text.bodyLarge?.copyWith(color: c.text2),
      labelStyle: text.bodyMedium,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: c.tint, width: 2)),
      errorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: c.urgent, width: 1.5)),
      focusedErrorBorder: fieldBorder.copyWith(
          borderSide: BorderSide(color: c.urgent, width: 2)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF2A3036),
      contentTextStyle: text.bodyMedium?.copyWith(color: Colors.white),
      actionTextColor: const Color(0xFF5FE3D9),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.field)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.card,
      showDragHandle: true,
      dragHandleColor: c.divider,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AppRadius.sheet))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.tintText,
        textStyle: text.labelLarge,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.tint),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: c.card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sheet)),
    ),
  );
}
