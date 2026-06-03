// lib/core/constants/app_theme.dart
import 'package:flutter/material.dart';
import 'package:movie_hub/core/constants/app_colors.dart';

class AppTheme {
  // 🎨 Brand Colors
  static const Color _brandGreen = Color(0xFF22C55E);
  static const Color _brandGreenDark = Color(0xFF16A34A);
  static const Color _brandGreenLight = Color(0xFF4ADE80);

  // 🌙 DARK THEME (DEFAULT - Cinematic + Green Branding)
  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: _brandGreen,
    scaffoldBackgroundColor: const Color(0xFF0B0F0C), // Deep dark with green tint
    fontFamily: 'DarkGrotesque',

    colorScheme: const ColorScheme.dark(
      primary: _brandGreen,
      secondary: _brandGreenDark,
      tertiary: _brandGreenLight,
      surface: Color(0xFF18221B), // Dark surface with subtle green
      background: Color(0xFF0B0F0C),
      error: Colors.red,
      onPrimary: Colors.black,
      onSecondary: Colors.white,
      onSurface: Colors.white,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'DarkGrotesque',
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),

    // ✨ Premium Button Style
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _brandGreen,
        foregroundColor: Colors.black,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    // Outline Button Style
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _brandGreen,
        side: const BorderSide(color: _brandGreen, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    // Text Button Style
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _brandGreen,
        textStyle: const TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    // Card Theme
    cardTheme: CardThemeData(
      color: const Color(0xFF18221B),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
    ),

    // Input Decoration - Premium Focus Border
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF18221B),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _brandGreen, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: const TextStyle(
        color: Color(0xFF6B7280),
        fontSize: 14,
      ),
      labelStyle: const TextStyle(
        color: Color(0xFF9CA3AF),
        fontSize: 14,
      ),
    ),

    // Bottom Sheet Theme - ✅ Fixed
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF18221B),
      modalBackgroundColor: Color(0xFF18221B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      elevation: 0,
    ),

    // Dialog Theme - ✅ FIXED: Changed from DialogTheme to DialogThemeData
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF18221B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'DarkGrotesque',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14,
        color: Color(0xFF9CA3AF),
      ),
    ),

    // Popup Menu Theme - ✅ Fixed
    popupMenuTheme: const PopupMenuThemeData(
      color: Color(0xFF18221B),
      surfaceTintColor: Color(0xFF18221B),
      elevation: 4,
    ),

    // Navigation Bar Theme - ✅ Fixed
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF18221B),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: _brandGreen.withOpacity(0.2),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _brandGreen,
          );
        }
        return const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF9CA3AF),
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: _brandGreen, size: 24);
        }
        return const IconThemeData(color: Color(0xFF9CA3AF), size: 24);
      }),
    ),

    // Tab Bar Theme
    tabBarTheme: const TabBarThemeData(
      labelColor: _brandGreen,
      unselectedLabelColor: Color(0xFF9CA3AF),
      indicatorColor: _brandGreen,
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
    ),

    // Chip Theme - ✅ Fixed
    chipTheme: ChipThemeData(
      backgroundColor: const Color(0xFF18221B),
      selectedColor: _brandGreen.withOpacity(0.2),
      labelStyle: const TextStyle(
        fontSize: 13,
        color: Colors.white,
      ),
      secondaryLabelStyle: const TextStyle(
        fontSize: 13,
        color: _brandGreen,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide.none,
      ),
    ),

    // Divider Theme
    dividerTheme: const DividerThemeData(
      color: Color(0xFF2D3A30),
      thickness: 0.5,
      space: 1,
    ),

    // Progress Indicator Theme
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _brandGreen,
      circularTrackColor: Color(0xFF2D3A30),
    ),

    // Scrollbar Theme - ✅ Fixed
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(_brandGreen),
      thickness: WidgetStateProperty.all(4.0),
      radius: const Radius.circular(8),
    ),
  );

  // ☀️ LIGHT THEME (Optional - when user switches)
  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: _brandGreen,
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    fontFamily: 'DarkGrotesque',

    colorScheme: const ColorScheme.light(
      primary: _brandGreen,
      secondary: _brandGreenDark,
      tertiary: _brandGreenLight,
      surface: Colors.white,
      background: Color(0xFFF8FAFC),
      error: Colors.red,
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: Colors.black87,
    ),

    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.black87,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'DarkGrotesque',
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: _brandGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _brandGreen,
        side: const BorderSide(color: _brandGreen, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: _brandGreen,
        textStyle: const TextStyle(
          fontFamily: 'DarkGrotesque',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),

    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
    ),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _brandGreen, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),

    // Bottom Sheet Theme - ✅ Fixed
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      modalBackgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),

    // Dialog Theme - ✅ FIXED: Changed from DialogTheme to DialogThemeData
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'DarkGrotesque',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      contentTextStyle: TextStyle(
        fontSize: 14,
        color: Color(0xFF6B7280),
      ),
    ),

    // Navigation Bar Theme - ✅ Fixed
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: _brandGreen.withOpacity(0.1),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: _brandGreen,
          );
        }
        return const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Color(0xFF6B7280),
        );
      }),
    ),

    // Divider Theme
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE5E7EB),
      thickness: 0.5,
    ),

    // Progress Indicator Theme
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: _brandGreen,
    ),
  );

  // Helper method to get responsive spacing
  static EdgeInsets paddingAll(double value) => EdgeInsets.all(value);
  static EdgeInsets paddingSymmetric({double horizontal = 0, double vertical = 0})
  => EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
}