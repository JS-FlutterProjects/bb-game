import 'package:flutter/material.dart';

/// App Design System — Block Streak
/// Premium theme with full design tokens

/// ==================== COLOR PALETTE ====================

class AppColors {
  // Primary Colors - Premium Blue
  static const Color primaryLight = Color(0xFF80C2FF);    // Soft Blue
  static const Color primary = Color(0xFF4DA6FF);          // Premium Blue
  static const Color primaryDark = Color(0xFF2A84E6);      // Deep Blue

  // Secondary Colors - White & Slate
  static const Color secondaryLight = Color(0xFFFFFFFF);   // Pure White
  static const Color secondary = Color(0xFFF1F5F9);        // Slate 100
  static const Color secondaryDark = Color(0xFFE2E8F0);    // Slate 200

  // Accent & Reward Colors
  static const Color accentGreen = Color(0xFF4CD964);      // Success Green
  static const Color accentRed = Color(0xFFFF4D4D);        // Error Red
  static const Color accentOrange = Color(0xFFFFB347);     // Reward Orange
  static const Color premiumPurple = Color(0xFF9B6DFF);    // Premium Purple

  // Background Colors - Light Theme
  static const Color backgroundLight = Color(0xFFF8FAFC);  // Off-white
  static const Color surfaceLight = Color(0xFFFFFFFF);     // Pure White
  static const Color dividerLight = Color(0xFFE2E8F0);

  // Background Colors - Dark Theme (Deep Slate)
  static const Color backgroundDark = Color(0xFF0F172A);   // Slate 900
  static const Color surfaceDark = Color(0xFF1E293B);      // Slate 800
  static const Color cardDark = Color(0xFF334155);         // Slate 700
  static const Color dividerDark = Color(0xFF334155);

  // Text Colors - Light Theme
  static const Color textPrimaryLight = Color(0xFF0F172A); // Slate 900
  static const Color textSecondaryLight = Color(0xFF475569); // Slate 600
  static const Color textTertiaryLight = Color(0xFF94A3B8);  // Slate 400

  // Text Colors - Dark Theme
  static const Color textPrimaryDark = Color(0xFFF8FAFC);  // Slate 50
  static const Color textSecondaryDark = Color(0xFFCBD5E1);  // Slate 300
  static const Color textTertiaryDark = Color(0xFF94A3B8);   // Slate 400

  // Semantic Colors
  static const Color success = Color(0xFF4CD964);
  static const Color warning = Color(0xFFFFB347);
  static const Color error = Color(0xFFFF4D4D);
  static const Color info = Color(0xFF06B6D4);             // Cyan

  // Header Gradient
  static const List<Color> gradientHeader = [
    Color(0xFF4DA6FF), // Primary Blue
    Color(0xFF9B6DFF), // Premium Purple
  ];

  // Game-specific gradients
  static const List<Color> gradientSplash = [
    Color(0xFF0F172A), // Background Dark
    Color(0xFF2A84E6), // Primary Dark
    Color(0xFF9B6DFF), // Premium Purple
  ];

  // Block glow colors (for premium feel)
  static const Color blockGlow = Color(0x66FFFFFF);

  AppColors._();
}

/// ==================== TYPOGRAPHY ====================

class AppTypography {
  // Use the default font family but with consistent styling
  // To use Google Fonts, add google_fonts package and update these

  static const TextStyle displayLarge = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.5,
    height: 1.1,
  );

  static const TextStyle displayMedium = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
    height: 1.2,
  );

  static const TextStyle headlineLarge = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static const TextStyle headlineMedium = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static const TextStyle titleLarge = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const TextStyle titleMedium = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.0,
  );

  // Game-specific text styles
  static const TextStyle scoreDisplay = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w900,
    height: 1,
    letterSpacing: -1,
  );

  static const TextStyle comboText = TextStyle(
    fontSize: 36,
    fontWeight: FontWeight.w900,
    letterSpacing: 1,
  );

  static const TextStyle floatingScore = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
  );

  AppTypography._();
}

/// ==================== SPACING ====================

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  
  static const double screenPadding = 16;
  static const double buttonHeight = 48;
  static const double iconSizeSmall = 20;
  static const double iconSizeMedium = 24;
  static const double iconSizeLarge = 32;
}

/// ==================== BORDER RADIUS ====================

class AppBorderRadius {
  static const double none = 0;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double circular = 9999;
}

/// ==================== SHADOWS ====================

class AppShadows {
  static List<BoxShadow> soft(Color color) => [
    BoxShadow(
      color: color.withOpacity(0.15),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> glow(Color color) => [
    BoxShadow(
      color: color.withOpacity(0.4),
      blurRadius: 16,
      spreadRadius: 2,
    ),
  ];

  static List<BoxShadow> card(bool isDark) => [
    BoxShadow(
      color: isDark ? Colors.black26 : Colors.black12,
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  AppShadows._();
}

/// ==================== ANIMATIONS ====================

class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
  static const Duration splash = Duration(milliseconds: 800);

  AppDurations._();
}
