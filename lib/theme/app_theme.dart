import 'package:flutter/material.dart';

/// Centralized color palette for MindGrid.
/// Adopts the Midnight Slate / Deep Navy aesthetic from the reference architecture,
/// complemented by vibrant, accessible colors for the memory grid.
class AppColors {
  const AppColors._();

  // Backgrounds
  static const Color backgroundPrimary = Color(0xFF0F172A); // Slate 900
  static const Color backgroundSecondary = Color(0xFF131D33); // Deep Midnight Blue
  static const Color backgroundTertiary = Color(0xFF0B1120); // Obsidian Slate 950

  // Surfaces & Cards
  static const Color surface = Color(0xFF1E293B); // Slate 800 - Standard Card
  static const Color surfaceElevated = Color(0xFF334155); // Slate 700 - Chip / Elevated
  static const Color surfaceDark = Color(0xFF0F172A); // Slate 900 - Dark panel
  static const Color surfaceTranslucent = Color(0xBF1E293B); // Slate 800 at 75% opacity

  // Borders
  static const Color border = Color(0xFF334155); // Slate 700
  static const Color borderHairline = Color(0x14FFFFFF); // White at 8% opacity
  static const Color borderSubtle = Color(0x24FFFFFF); // White at 14% opacity
  static const Color borderFocus = Color(0xFF38BDF8); // Sky 400

  // Typography & Icons
  static const Color textPrimary = Color(0xFFF8FAFC); // Slate 50 - Bright white
  static const Color textSecondary = Color(0xFF94A3B8); // Slate 400 - Muted slate
  static const Color textMuted = Color(0xFF64748B); // Slate 500 - Deep muted

  // Accents & Semantics
  static const Color accent = Color(0xFF38BDF8); // Sky 400 - Primary interactive accent
  static const Color accentDark = Color(0xFF0284C7); // Sky 600

  static const Color success = Color(0xFF10B981); // Emerald 500
  static const Color successText = Color(0xFF4ADE80); // Emerald 400
  static const Color successSurface = Color(0xFF064E3B); // Emerald 900

  static const Color warning = Color(0xFFFBBF24); // Amber 400
  static const Color warningText = Color(0xFFFDE68A); // Amber 200
  static const Color warningSurface = Color(0xFF78350F); // Amber 900

  static const Color error = Color(0xFFEF4444); // Red 500
  static const Color errorText = Color(0xFFFCA5A5); // Red 300
  static const Color errorSurface = Color(0xFF7F1D1D); // Red 900

  static const Color lives = Color(0xFFEF4444); // Heart / Lives red
  static const Color hints = Color(0xFFFBBF24); // Lightbulb / Hints amber
  static const Color replay = Color(0xFFA855F7); // Replay / Ad purple

  static const Color locked = Color(0xFF475569); // Slate 600
  static const Color lockedSurface = Color(0x80131D33); // Deep Midnight Blue at 50% opacity

  // Campaign Level Tile & Difficulty Tokens (Aligned with Graph Coloring)
  static const Color tileSurface = Color(0xFF111827); // Deep Slate Node interior
  static const Color tileBorderEmerald = Color(0xFF00C995); // Emerald outline
  static const Color tileCurrentHighlight = Color(0xFF00E5AA); // Bright emerald/cyan highlight
  static const Color tileText = Color(0xFFE5EDF5); // Soft crisp off-white
  static const Color hardAccent = Color(0xFFF43F5E); // Rose 500 for Hard levels (5, 10, 15)
  static const Color finaleAccent = Color(0xFFF59E0B); // Amber 500 Gold for Chapter Finale (20)

  // MindGrid Board Tokens
  static const Color gridBackground = Color(0xFF152238); // Deep Navy Board Canvas
  static const Color gridCellEmpty = Color(0xFF1E293B); // Slate 800
  static const Color gridCellBorder = Color(0xFF334155); // Slate 700
  static const Color gridCellSelected = Color(0xFF38BDF8); // Sky 400 Highlight
  static const Color gridCellLocked = Color(0xFF10B981); // Emerald 500 Confirmation

  // Vibrant Palette for Memory Grid Cells
  static const Color gridRed = Color(0xFFEF4444);
  static const Color gridBlue = Color(0xFF3B82F6);
  static const Color gridYellow = Color(0xFFF59E0B);
  static const Color gridGreen = Color(0xFF10B981);
  static const Color gridPurple = Color(0xFF8B5CF6);
  static const Color gridOrange = Color(0xFFF97316);
  static const Color gridCyan = Color(0xFF06B6D4);
  static const Color gridPink = Color(0xFFEC4899);
}

/// Centralized Material 3 Dark Theme for MindGrid.
class AppTheme {
  const AppTheme._();

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.backgroundPrimary,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.accentDark,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.textPrimary,
        onError: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.backgroundPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: Colors.white70),
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.2,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 16,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: AppColors.borderSubtle,
            width: 1.2,
          ),
        ),
        titleTextStyle: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
        contentTextStyle: const TextStyle(
          color: Color(0xFFCBD5E1),
          fontSize: 14,
          height: 1.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: AppColors.borderHairline),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
