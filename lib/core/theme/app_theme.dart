import 'package:material_ui/material_ui.dart';

/// Design tokens for IponQuest:
/// Atmospheric deep cobalt-to-midnight fintech aesthetic — clean, slightly futuristic,
/// zero neon lights or glows.
class AppColors {
  // Signature dark atmospheric palette (inspired by modern dark fintech UI)
  static const darkCanvas = Color(0xFF070B16);
  static const darkSurface = Color(0xFF11182B);
  static const darkSurfaceAlt = Color(0xFF19223B);
  static const darkBorder = Color(0xFF243050);
  static const darkTextPrimary = Color(0xFFF5F7FC);
  static const darkTextSecondary = Color(0xFF9BA7C4);
  static const darkTextMuted = Color(0xFF6B7898);

  // Atmospheric hero gradient stops — Dark (deep cobalt -> navy -> midnight)
  static const heroGradientTop = Color(0xFF1E44B8);
  static const heroGradientMid = Color(0xFF0F2266);
  static const heroGradientBottom = Color(0xFF070B16);

  // Atmospheric hero gradient stops — Light (soft cobalt mist -> alabaster)
  static const lightHeroGradientTop = Color(0xFFD8E4FC);
  static const lightHeroGradientMid = Color(0xFFECF1FC);
  static const lightHeroGradientBottom = Color(0xFFF6F7F9);

  // Light mode fallback palette
  static const lightCanvas = Color(0xFFF6F7F9);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceAlt = Color(0xFFECEFF4);
  static const lightBorder = Color(0xFFE2E6EE);
  static const lightTextPrimary = Color(0xFF101520);
  static const lightTextSecondary = Color(0xFF5D6679);
  static const lightTextMuted = Color(0xFF8C95A6);

  // Refined muted semantic accents (no neon)
  static const accentLight = Color(0xFF2850C8);
  static const accentDark = Color(0xFF4C74EB);

  static const incomeLight = Color(0xFF1F7A5C);
  static const incomeDark = Color(0xFF47B38B);
  static const incomeTintLight = Color(0xFFE8F4EF);
  static const incomeTintDark = Color(0xFF132D2B);

  static const expenseLight = Color(0xFFB84A39);
  static const expenseDark = Color(0xFFE07A6B);
  static const expenseTintLight = Color(0xFFF9ECEA);
  static const expenseTintDark = Color(0xFF2D1B24);

  static const destructiveLight = Color(0xFFC0392B);
  static const destructiveDark = Color(0xFFE0665B);
}

class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.income,
    required this.incomeTint,
    required this.expense,
    required this.expenseTint,
    required this.destructive,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color income;
  final Color incomeTint;
  final Color expense;
  final Color expenseTint;
  final Color destructive;

  static const light = AppPalette(
    canvas: AppColors.lightCanvas,
    surface: AppColors.lightSurface,
    surfaceAlt: AppColors.lightSurfaceAlt,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textMuted: AppColors.lightTextMuted,
    accent: AppColors.accentLight,
    income: AppColors.incomeLight,
    incomeTint: AppColors.incomeTintLight,
    expense: AppColors.expenseLight,
    expenseTint: AppColors.expenseTintLight,
    destructive: AppColors.destructiveLight,
  );

  static const dark = AppPalette(
    canvas: AppColors.darkCanvas,
    surface: AppColors.darkSurface,
    surfaceAlt: AppColors.darkSurfaceAlt,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    accent: AppColors.accentDark,
    income: AppColors.incomeDark,
    incomeTint: AppColors.incomeTintDark,
    expense: AppColors.expenseDark,
    expenseTint: AppColors.expenseTintDark,
    destructive: AppColors.destructiveDark,
  );

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? income,
    Color? incomeTint,
    Color? expense,
    Color? expenseTint,
    Color? destructive,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      income: income ?? this.income,
      incomeTint: incomeTint ?? this.incomeTint,
      expense: expense ?? this.expense,
      expenseTint: expenseTint ?? this.expenseTint,
      destructive: destructive ?? this.destructive,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeTint: Color.lerp(incomeTint, other.incomeTint, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseTint: Color.lerp(expenseTint, other.expenseTint, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.dark;
}

class AppTheme {
  static const displayFont = 'SpaceGrotesk';
  static const bodyFont = 'PlusJakartaSans';
  static const tabularFigures = [FontFeature.tabularFigures()];
  static const boldVariation = [FontVariation('wght', 700)];
  static const semiBoldVariation = [FontVariation('wght', 600)];
  static const mediumVariation = [FontVariation('wght', 500)];

  static ThemeData light() => _buildTheme(Brightness.light, AppPalette.light);
  static ThemeData dark() => _buildTheme(Brightness.dark, AppPalette.dark);

  static ThemeData _buildTheme(Brightness brightness, AppPalette palette) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.accent,
      onPrimary: Colors.white,
      secondary: palette.income,
      onSecondary: Colors.white,
      error: palette.destructive,
      onError: Colors.white,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      outline: palette.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: bodyFont,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.canvas,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: palette.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border.withValues(alpha: 0.7),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceAlt,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.accent, width: 1.5),
        ),
        hintStyle: TextStyle(color: palette.textMuted, fontSize: 15),
      ),
      textTheme: TextTheme(
        displaySmall: TextStyle(
          fontFamily: displayFont,
          color: palette.textPrimary,
          fontSize: 38,
          fontWeight: FontWeight.w700,
          fontVariations: boldVariation,
          letterSpacing: -1.2,
          fontFeatures: tabularFigures,
        ),
        headlineMedium: TextStyle(
          fontFamily: displayFont,
          color: palette.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          fontVariations: boldVariation,
          letterSpacing: -0.6,
        ),
        titleMedium: TextStyle(
          color: palette.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          fontVariations: semiBoldVariation,
          letterSpacing: -0.2,
        ),
        bodyMedium: TextStyle(
          color: palette.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w400,
        ),
        bodySmall: TextStyle(
          color: palette.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
        labelMedium: TextStyle(
          color: palette.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          fontVariations: semiBoldVariation,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
