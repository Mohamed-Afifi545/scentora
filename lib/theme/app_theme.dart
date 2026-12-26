import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Light Mode — Luxury Niche Boutique (Warm Alabaster, Champagne & Antique Gold)
  static const Color lightBg = Color(0xFFFAF6F0);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF3ECE1);
  static const Color lightBorder = Color(0xFFE7DCCB);
  static const Color lightText = Color(0xFF231B15);
  static const Color lightTextMuted = Color(0xFF7A6B5D);
  static const Color gold = Color(0xFFB8924A);
  static const Color goldDeep = Color(0xFF967231);
  static const Color goldSoft = Color(0xFFEBD9B7);
  static const Color roseBronze = Color(0xFF9E6B5C);

  // Dark Mode — Obsidian Boutique
  static const Color darkBg = Color(0xFF14110F);
  static const Color darkSurface = Color(0xFF1E1916);
  static const Color darkSurfaceAlt = Color(0xFF28221E);
  static const Color darkBorder = Color(0xFF382F29);
  static const Color darkText = Color(0xFFF5EFE6);
  static const Color darkTextMuted = Color(0xFFA99B8D);
  static const Color darkGold = Color(0xFFD4AF6A);

  /// Fragrantica-inspired authentic color palette for main accords
  static Color accordColor(String accordName) {
    final key = accordName.toLowerCase().trim();
    if (key.contains('amber')) return const Color(0xFFD47B2B);
    if (key.contains('vanilla')) return const Color(0xFFE3C57E);
    if (key.contains('wood')) return const Color(0xFF8A5E3B);
    if (key.contains('oud')) return const Color(0xFF5C3A28);
    if (key.contains('rose')) return const Color(0xFFC95A74);
    if (key.contains('white floral')) return const Color(0xFFDFD5C5);
    if (key.contains('floral')) return const Color(0xFFD8849B);
    if (key.contains('citrus')) return const Color(0xFFE7B83C);
    if (key.contains('sweet') || key.contains('caramel') || key.contains('gourmand')) {
      return const Color(0xFFD96B6B);
    }
    if (key.contains('warm spicy') || key.contains('cinnamon')) {
      return const Color(0xFFB8472F);
    }
    if (key.contains('fresh spicy')) return const Color(0xFF6B9E78);
    if (key.contains('aromatic') || key.contains('herbal') || key.contains('lavender')) {
      return const Color(0xFF6E8B74);
    }
    if (key.contains('fresh') || key.contains('ozonic') || key.contains('aquatic') || key.contains('marine')) {
      return const Color(0xFF5FA2B8);
    }
    if (key.contains('musk') || key.contains('powdery')) {
      return const Color(0xFFC3A8A8);
    }
    if (key.contains('fruity') || key.contains('cherry') || key.contains('berry')) {
      return const Color(0xFFC75B6F);
    }
    if (key.contains('leather') || key.contains('smoky') || key.contains('tobacco')) {
      return const Color(0xFF6E4E3E);
    }
    if (key.contains('green')) return const Color(0xFF5B8C5A);
    if (key.contains('patchouli') || key.contains('earthy')) {
      return const Color(0xFF7B6349);
    }
    if (key.contains('coffee') || key.contains('cacao') || key.contains('chocolate')) {
      return const Color(0xFF634133);
    }
    if (key.contains('balsamic') || key.contains('resinous')) {
      return const Color(0xFFA66635);
    }
    if (key.contains('lactonic') || key.contains('almond') || key.contains('nutty')) {
      return const Color(0xFFD2B490);
    }
    if (key.contains('boozy') || key.contains('rum') || key.contains('cognac')) {
      return const Color(0xFF9C4D30);
    }
    return const Color(0xFFB8924A);
  }

  /// Ensures readable text contrast on an accord bar
  static Color accordTextColor(Color bg) {
    return bg.computeLuminance() > 0.52
        ? const Color(0xFF231B15)
        : const Color(0xFFFFFFFF);
  }
}

class AppTheme {
  static TextTheme _buildTextTheme(TextTheme base, bool isArabic, Color primaryText, Color mutedText) {
    if (isArabic) {
      return GoogleFonts.cairoTextTheme(base).apply(
        bodyColor: primaryText,
        displayColor: primaryText,
      );
    }
    final body = GoogleFonts.plusJakartaSansTextTheme(base).apply(
      bodyColor: primaryText,
      displayColor: primaryText,
    );
    return body.copyWith(
      displayLarge: GoogleFonts.playfairDisplay(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: primaryText,
        letterSpacing: -0.3,
      ),
      displayMedium: GoogleFonts.playfairDisplay(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      headlineMedium: GoogleFonts.playfairDisplay(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      headlineSmall: GoogleFonts.playfairDisplay(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      titleLarge: GoogleFonts.playfairDisplay(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      bodySmall: body.bodySmall?.copyWith(color: mutedText),
    );
  }

  static ThemeData light(bool isArabic) {
    final base = ThemeData.light(useMaterial3: true);
    final textTheme = _buildTextTheme(
      base.textTheme,
      isArabic,
      AppColors.lightText,
      AppColors.lightTextMuted,
    );

    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary: AppColors.gold,
        onPrimary: Colors.white,
        secondary: AppColors.roseBronze,
        onSecondary: Colors.white,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightText,
        surfaceContainerHighest: AppColors.lightSurfaceAlt,
        outline: AppColors.lightBorder,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.lightBg,
        foregroundColor: AppColors.lightText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.lightBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.lightSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.lightSurfaceAlt,
        selectedColor: AppColors.gold.withValues(alpha: 0.2),
        side: const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.lightSurface,
        indicatorColor: AppColors.gold.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.goldDeep : AppColors.lightTextMuted,
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.lightText,
        foregroundColor: AppColors.goldSoft,
        elevation: 3,
      ),
    );
  }

  static ThemeData dark(bool isArabic) {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = _buildTextTheme(
      base.textTheme,
      isArabic,
      AppColors.darkText,
      AppColors.darkTextMuted,
    );

    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.darkGold,
        onPrimary: AppColors.darkBg,
        secondary: AppColors.roseBronze,
        onSecondary: Colors.white,
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkText,
        surfaceContainerHighest: AppColors.darkSurfaceAlt,
        outline: AppColors.darkBorder,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkBg,
        foregroundColor: AppColors.darkText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineSmall,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.darkBorder, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.darkGold, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppColors.darkSurfaceAlt,
        selectedColor: AppColors.darkGold.withValues(alpha: 0.22),
        side: const BorderSide(color: AppColors.darkBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: AppColors.darkGold.withValues(alpha: 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppColors.darkGold : AppColors.darkTextMuted,
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.darkGold,
        foregroundColor: AppColors.darkBg,
        elevation: 3,
      ),
    );
  }
}
