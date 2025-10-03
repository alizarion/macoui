import 'package:flutter/material.dart';

/// Maritime-themed color palette and theme configuration
class AppTheme {
  // Primary colors - Ocean blues
  static const Color primaryBlue = Color(0xFF0077BE);
  static const Color deepOcean = Color(0xFF003D5B);
  static const Color lightWave = Color(0xFF5FA8D3);

  // Accent colors
  static const Color nauticalRed = Color(0xFFD32F2F);
  static const Color buoyGreen = Color(0xFF00897B);

  // Neutral colors
  static const Color anthracite = Color(0xFF37474F);
  static const Color lightGray = Color(0xFFECEFF1);
  static const Color white = Color(0xFFFFFFFF);

  // Dark mode colors
  static const Color darkBackground = Color(0xFF1A237E);
  static const Color darkSurface = Color(0xFF0D47A1);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,

      colorScheme: ColorScheme.light(
        primary: primaryBlue,
        secondary: buoyGreen,
        error: nauticalRed,
        surface: white,
        onPrimary: white,
        onSecondary: white,
        onSurface: anthracite,
      ),

      scaffoldBackgroundColor: lightGray,

      appBarTheme: const AppBarTheme(
        backgroundColor: deepOcean,
        foregroundColor: white,
        elevation: 2,
        centerTitle: false,
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryBlue,
        foregroundColor: white,
      ),

      cardTheme: CardTheme(
        color: white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      drawerTheme: const DrawerThemeData(
        backgroundColor: white,
      ),

      // Typography - High readability for outdoor use
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: deepOcean,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: anthracite,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          color: anthracite,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: anthracite,
        ),
      ),

      iconTheme: const IconThemeData(
        color: deepOcean,
        size: 24,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,

      colorScheme: ColorScheme.dark(
        primary: lightWave,
        secondary: buoyGreen,
        error: nauticalRed,
        surface: darkSurface,
        onPrimary: white,
        onSecondary: white,
        onSurface: white,
      ),

      scaffoldBackgroundColor: darkBackground,

      appBarTheme: AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: white,
        elevation: 2,
        centerTitle: false,
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: lightWave,
        foregroundColor: white,
      ),

      cardTheme: CardTheme(
        color: darkSurface,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      drawerTheme: DrawerThemeData(
        backgroundColor: darkSurface,
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: white,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: white,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          color: white,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: lightGray,
        ),
      ),

      iconTheme: const IconThemeData(
        color: white,
        size: 24,
      ),
    );
  }
}
