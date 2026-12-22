import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens and ThemeData for ELT LAVE-AUTO.
class AppColors {
  AppColors._();

  static const Color primaryNavy = Color(0xFF0A1636);
  static const Color onPrimaryNavy = Color(0xFFFFFFFF);
  static const Color secondaryNavy = Color(0xFF0F2042);
  static const Color onSecondaryNavy = Color(0xFFFFFFFF);

  static const Color aquaAccent = Color(0xFF00C2CB);
  static const Color onAquaAccent = Color(0xFF002022);
  static const Color aquaLight = Color(0xFFE0F7F9);
  static const Color onAquaLight = Color(0xFF0A1636);
  static const Color aquaInk = Color(0xFF00696E);

  static const Color surfaceBg = Color(0xFFF8FAFC);
  static const Color onSurfaceBg = Color(0xFF0F172A);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color onSurfaceCard = Color(0xFF0F172A);

  static const Color textMain = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color outline = Color(0xFFCBD5E1);
  static const Color outlineSubtle = Color(0xFFE2E8F0);

  static const Color error = Color(0xFFBA1A1A);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF059669);
  static const Color onSuccess = Color(0xFF1C1C1C);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double section = 40;
  static const double xxl = 48;
  static const double pageMargin = 24;
}

class AppRadius {
  AppRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double full = 9999;
}

class AppTheme {
  AppTheme._();

  static const SystemUiOverlayStyle systemUiOverlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  );

  static const SystemUiOverlayStyle darkSystemUiOverlayStyle =
      SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  );

  static TextTheme get textTheme {
    final baseBody = GoogleFonts.interTextTheme();
    return baseBody.copyWith(
      headlineLarge: GoogleFonts.plusJakartaSans(
        fontSize: 28,
        height: 34 / 28,
        letterSpacing: -0.5,
        fontWeight: FontWeight.w700,
        color: AppColors.textMain,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.3,
        fontWeight: FontWeight.w700,
        color: AppColors.textMain,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        height: 24 / 16,
        letterSpacing: -0.1,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: AppColors.textMain,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: AppColors.textMain,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        fontSize: 16,
        height: 20 / 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textMain,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textMain,
      ),
      labelSmall: GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.surfaceBg,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryNavy,
        onPrimary: AppColors.onPrimaryNavy,
        secondary: AppColors.aquaAccent,
        onSecondary: AppColors.onAquaAccent,
        surface: AppColors.surfaceCard,
        onSurface: AppColors.textMain,
        error: AppColors.error,
        onError: AppColors.onError,
        outline: AppColors.outline,
      ),
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        systemOverlayStyle: systemUiOverlayStyle,
        backgroundColor: AppColors.surfaceCard,
        foregroundColor: AppColors.textMain,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: const BorderSide(color: AppColors.outlineSubtle),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryNavy,
        contentTextStyle: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceCard,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.aquaAccent, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryNavy,
          foregroundColor: AppColors.onPrimaryNavy,
          minimumSize: const Size(double.infinity, 50),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryNavy,
          side: const BorderSide(color: AppColors.outline),
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
      ),
    );
  }
}
