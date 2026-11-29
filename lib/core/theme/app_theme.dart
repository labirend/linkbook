import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/models/settings_model.dart';

class AppColors {
  // Black Theme (Default Dark)
  static const blackPrimary = Color(0xFF1A1A1A);
  static const blackBackground = Color(0xFF0A0A0A);
  static const blackSurface = Color(0xFF1E1E1E);
  static const blackAccent = Color(0xFF6C63FF);

  // Blue Theme
  static const bluePrimary = Color(0xFF2979FF);
  static const blueBackground = Color(0xFF0A1628);
  static const blueSurface = Color(0xFF132744);
  static const blueAccent = Color(0xFF64B5F6);

  // Purple Theme
  static const purplePrimary = Color(0xFF7C4DFF);
  static const purpleBackground = Color(0xFF0F0A1A);
  static const purpleSurface = Color(0xFF1E1433);
  static const purpleAccent = Color(0xFFB388FF);

  // Red Theme
  static const redPrimary = Color(0xFFFF5252);
  static const redBackground = Color(0xFF1A0A0A);
  static const redSurface = Color(0xFF2A1212);
  static const redAccent = Color(0xFFFF8A80);

  // White Theme (Light)
  static const whitePrimary = Color(0xFF5C6BC0);
  static const whiteBackground = Color(0xFFF8F9FE);
  static const whiteSurface = Color(0xFFFFFFFF);
  static const whiteAccent = Color(0xFF26A69A);
}

class AppThemeData {
  static ThemeData getTheme(AppTheme theme) {
    switch (theme) {
      case AppTheme.black:
        return _blackTheme;
      case AppTheme.blue:
        return _blueTheme;
      case AppTheme.purple:
        return _purpleTheme;
      case AppTheme.red:
        return _redTheme;
      case AppTheme.white:
        return _whiteTheme;
    }
  }

  static TextTheme _textTheme(Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark().textTheme
        : ThemeData.light().textTheme;
    return GoogleFonts.interTextTheme(base);
  }

  static ThemeData _buildTheme({
    required Color primary,
    required Color background,
    required Color surface,
    required Color accent,
    required Brightness brightness,
  }) {
    final isLight = brightness == Brightness.light;
    final onSurface = isLight ? Colors.black87 : Colors.white;
    final colorScheme = isLight
        ? ColorScheme.light(
            primary: primary,
            secondary: accent,
            surface: surface,
            onPrimary: Colors.white,
            onSecondary: isLight ? Colors.black : Colors.white,
            onSurface: onSurface,
          )
        : ColorScheme.dark(
            primary: primary,
            secondary: accent,
            surface: surface,
            onPrimary: Colors.white,
            onSecondary: Colors.white,
            onSurface: onSurface,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      textTheme: _textTheme(brightness),
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: primary.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary.withValues(alpha: 0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary.withValues(alpha: 0.15)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: DividerThemeData(
        color: primary.withValues(alpha: 0.08),
        thickness: 1,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: onSurface.withValues(alpha: 0.5),
        indicatorColor: primary,
        labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.inter(fontWeight: FontWeight.w400, fontSize: 13),
      ),
      popupMenuTheme: PopupMenuThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ThemeData get _blackTheme => _buildTheme(
    primary: AppColors.blackAccent,
    background: AppColors.blackBackground,
    surface: AppColors.blackSurface,
    accent: AppColors.blackAccent,
    brightness: Brightness.dark,
  );

  static ThemeData get _blueTheme => _buildTheme(
    primary: AppColors.bluePrimary,
    background: AppColors.blueBackground,
    surface: AppColors.blueSurface,
    accent: AppColors.blueAccent,
    brightness: Brightness.dark,
  );

  static ThemeData get _purpleTheme => _buildTheme(
    primary: AppColors.purplePrimary,
    background: AppColors.purpleBackground,
    surface: AppColors.purpleSurface,
    accent: AppColors.purpleAccent,
    brightness: Brightness.dark,
  );

  static ThemeData get _redTheme => _buildTheme(
    primary: AppColors.redPrimary,
    background: AppColors.redBackground,
    surface: AppColors.redSurface,
    accent: AppColors.redAccent,
    brightness: Brightness.dark,
  );

  static ThemeData get _whiteTheme => _buildTheme(
    primary: AppColors.whitePrimary,
    background: AppColors.whiteBackground,
    surface: AppColors.whiteSurface,
    accent: AppColors.whiteAccent,
    brightness: Brightness.light,
  );
}
