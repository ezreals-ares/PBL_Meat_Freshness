import 'package:flutter/material.dart';

/// Palet & token desain MeatFresh AI bertema Fresh Meat Culinary:
/// - `#A61D28` Fresh Ruby Meat Red (brand utama, tombol aktif, aksen inti)
/// - `#5C242C` Deep Burgundy Plum (header melengkung & permukaan pendukung)
/// - `#F5B81E` Warm Golden Amber (CTA utama & sorotan kontras tinggi)
/// - `#D96B43` Warm Terracotta (aksen AI/model & elemen sekunder hangat)
/// - `#1E8E5A` Rosemary Herb Green (khusus status semantik SEGAR agar tetap jelas)
class AppColors {
  // ─── Core Brand Palette (Fresh Meat Theme) ─────────────────
  static const Color primary = Color(0xFFA61D28); // Fresh Ruby Meat Red
  static const Color primaryDark = Color(0xFF7D121C); // Deep Marbled Burgundy
  static const Color primarySoft = Color(0xFFFCEBED); // Soft Rose Blush
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFA61D28);
  static const Color onPrimaryContainer = Color(0xFFFFFFFF);

  // ─── Meat Fresh Red Gradient (Hero Beranda) ────────────────
  static const Color meatRedLight = Color(0xFFC82D38);
  static const Color meatRed = Color(0xFFA61D28);
  static const Color meatRedDark = Color(0xFF7D121C);
  static const Color meatRedDeep = Color(0xFF5D0C14);

  // ─── Warm Golden Accent (Primary CTAs) ─────────────────────
  static const Color accent = Color(0xFFF5B81E); // Warm Golden Amber
  static const Color accentSoft = Color(0xFFFFF5DB);
  static const Color onAccent = Color(0xFF261315); // > 10:1 contrast on #F5B81E
  static const Color amberInk = Color(
    0xFF6A4300,
  ); // > 7:1 contrast on accentSoft

  // ─── Secondary Warm Terracotta (AI / Highlights) ───────────
  static const Color secondary = Color(0xFFD96B43); // Warm Terracotta
  static const Color secondaryDark = Color(0xFF9A3D1C); // Accessible ink
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFFD96B43);
  static const Color onSecondaryContainer = Color(0xFF4A1C0D);
  static const Color secondaryFixed = Color(0xFFFDEEE8);

  // ─── Tertiary Deep Burgundy-Plum (Headers & Support) ───────
  static const Color tertiary = Color(0xFF5C242C); // Warm Deep Burgundy
  static const Color tertiaryDark = Color(0xFF461920);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFF5C242C);
  static const Color tertiaryFixed = Color(0xFFF5E9EB);

  // ─── Warm Neutrals & Butcher-Paper Surfaces ────────────────
  static const Color bgCanvas = Color(0xFFFBF7F6);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color surfaceContainer = Color(0xFFF5EEEC);
  static const Color surfaceContainerHighest = Color(0xFFE3D6D2);

  // ─── Text Hierarchy (WCAG AA/AAA Compliant) ────────────────
  static const Color textPrimary = Color(0xFF241416);
  static const Color textSecondary = Color(0xFF6E5558);
  static const Color textTertiary = Color(0xFF9A8184);

  // ─── Subtle Warm Hairline Borders & Shadow Base ────────────
  static const Color borderSubtle = Color(0xFFEFE3E1);
  static const Color borderDefault = Color(0xFFE2D1CE);
  static const Color shadowBase = Color(0xFF3A0D12);

  // ─── Freshness Status Colors (Food-Safety Semantic) ────────
  static const Color statusFresh = Color(0xFF1E8E5A); // Rosemary Herb Green
  static const Color statusFreshSoft = Color(0xFFE6F5ED);
  static const Color statusFreshInk = Color(0xFF11603C);
  static const Color statusHalf = Color(0xFFF5B81E); // Golden Amber
  static const Color statusHalfSoft = Color(0xFFFFF5DB);
  static const Color statusSpoiled = Color(0xFFD9363E); // Alert Crimson
  static const Color statusSpoiledSoft = Color(0xFFFDECEC);
  static const Color statusSpoiledInk = Color(0xFF8F161D);

  // ─── Error & Warning Surfaces ──────────────────────────────
  static const Color error = Color(0xFFC92A32);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFDECEC);
  static const Color warningBg = Color(0xFFFFF7E2);
}

class AppShadows {
  static BoxShadow softCard({Color? color}) => BoxShadow(
    color: (color ?? AppColors.shadowBase).withValues(alpha: 0.08),
    offset: const Offset(0, 8),
    blurRadius: 24,
    spreadRadius: -2,
  );

  static BoxShadow softSm({Color? color}) => BoxShadow(
    color: (color ?? AppColors.shadowBase).withValues(alpha: 0.06),
    offset: const Offset(0, 4),
    blurRadius: 12,
    spreadRadius: -1,
  );

  static BoxShadow glow(Color color, {double alpha = 0.28}) => BoxShadow(
    color: color.withValues(alpha: alpha),
    offset: const Offset(0, 8),
    blurRadius: 20,
    spreadRadius: -3,
  );

  static BoxShadow navBar() => BoxShadow(
    color: AppColors.shadowBase.withValues(alpha: 0.09),
    offset: const Offset(0, -4),
    blurRadius: 22,
  );
}

class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
  static const double full = 9999;
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double margin = 20;
}

class AppTextStyles {
  static const String headlineFont = 'PlusJakartaSans';
  static const String bodyFont = 'PlusJakartaSans';

  static const TextStyle headlineLgMobile = TextStyle(
    fontFamily: headlineFont,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    height: 31 / 24,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );
  static const TextStyle headlineMd = TextStyle(
    fontFamily: headlineFont,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 28 / 21,
    letterSpacing: -0.25,
    color: AppColors.textPrimary,
  );
  static const TextStyle headlineSm = TextStyle(
    fontFamily: headlineFont,
    fontSize: 17,
    fontWeight: FontWeight.w700,
    height: 24 / 17,
    letterSpacing: -0.15,
    color: AppColors.textPrimary,
  );
  static const TextStyle bodyLg = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 24 / 16,
    color: AppColors.textPrimary,
  );
  static const TextStyle bodyMd = TextStyle(
    fontFamily: bodyFont,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 22 / 15,
    color: AppColors.textPrimary,
  );
  static const TextStyle bodySm = TextStyle(
    fontFamily: bodyFont,
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    height: 20 / 13.5,
    color: AppColors.textPrimary,
  );
  static const TextStyle labelLg = TextStyle(
    fontFamily: headlineFont,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 20 / 14,
    letterSpacing: 0.2,
    color: AppColors.textPrimary,
  );
  static const TextStyle labelMd = TextStyle(
    fontFamily: headlineFont,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    height: 17 / 12.5,
    letterSpacing: 0.2,
    color: AppColors.textPrimary,
  );
  static const TextStyle labelSm = TextStyle(
    fontFamily: headlineFont,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    height: 15 / 11,
    letterSpacing: 0.4,
    color: AppColors.textPrimary,
  );
}

/// Token warna permukaan, teks, dan border yang bergantung pada mode tema.
///
/// Nilai [light] identik dengan palet `AppColors` sehingga mode terang tidak
/// berubah sama sekali (backward-compatible dengan seluruh test lama), sementara
/// [dark] menghadirkan *Dark Fresh Meat Culinary*: permukaan hangat gelap
/// dengan teks terang berkontras WCAG AA/AAA.
@immutable
class AppSurfaceColors extends ThemeExtension<AppSurfaceColors> {
  final Color bgCanvas;
  final Color bgSurface;
  final Color surfaceContainer;
  final Color surfaceContainerHighest;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color borderSubtle;
  final Color borderDefault;
  final Color shadowBase;
  final Color primarySoft;
  final Color primaryDark;
  final Color secondaryFixed;
  final Color secondaryDark;
  final Color tertiaryFixed;
  final Color tertiaryInk;
  final Color accentSoft;
  final Color amberInk;
  final Color warningBg;
  final Color statusFreshSoft;
  final Color statusFreshInk;
  final Color statusSpoiledSoft;
  final Color statusSpoiledInk;
  final Color statusHalfSoft;
  final Color errorContainer;
  final Color errorInk;

  const AppSurfaceColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.surfaceContainer,
    required this.surfaceContainerHighest,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.borderSubtle,
    required this.borderDefault,
    required this.shadowBase,
    required this.primarySoft,
    required this.primaryDark,
    required this.secondaryFixed,
    required this.secondaryDark,
    required this.tertiaryFixed,
    required this.tertiaryInk,
    required this.accentSoft,
    required this.amberInk,
    required this.warningBg,
    required this.statusFreshSoft,
    required this.statusFreshInk,
    required this.statusSpoiledSoft,
    required this.statusSpoiledInk,
    required this.statusHalfSoft,
    required this.errorContainer,
    required this.errorInk,
  });

  /// Palet mode terang — nilai persis sama dengan `AppColors`.
  static const AppSurfaceColors light = AppSurfaceColors(
    bgCanvas: AppColors.bgCanvas,
    bgSurface: AppColors.bgSurface,
    surfaceContainer: AppColors.surfaceContainer,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    borderSubtle: AppColors.borderSubtle,
    borderDefault: AppColors.borderDefault,
    shadowBase: AppColors.shadowBase,
    primarySoft: AppColors.primarySoft,
    primaryDark: AppColors.primaryDark,
    secondaryFixed: AppColors.secondaryFixed,
    secondaryDark: AppColors.secondaryDark,
    tertiaryFixed: AppColors.tertiaryFixed,
    tertiaryInk: AppColors.tertiaryDark,
    accentSoft: AppColors.accentSoft,
    amberInk: AppColors.amberInk,
    warningBg: AppColors.warningBg,
    statusFreshSoft: AppColors.statusFreshSoft,
    statusFreshInk: AppColors.statusFreshInk,
    statusSpoiledSoft: AppColors.statusSpoiledSoft,
    statusSpoiledInk: AppColors.statusSpoiledInk,
    statusHalfSoft: AppColors.statusHalfSoft,
    errorContainer: AppColors.errorContainer,
    errorInk: AppColors.error,
  );

  /// Palet mode gelap — permukaan hangat gelap, teks terang, aksen brand tetap.
  static const AppSurfaceColors dark = AppSurfaceColors(
    bgCanvas: Color(0xFF141011),
    bgSurface: Color(0xFF1E181A),
    surfaceContainer: Color(0xFF2A2224),
    surfaceContainerHighest: Color(0xFF382D30),
    textPrimary: Color(0xFFF6EDEA),
    textSecondary: Color(0xFFC9B8B6),
    textTertiary: Color(0xFF9C8A88),
    borderSubtle: Color(0xFF33282A),
    borderDefault: Color(0xFF453638),
    shadowBase: Color(0xFF000000),
    primarySoft: Color(0xFF3A1D22),
    primaryDark: Color(0xFFFFB3B9),
    secondaryFixed: Color(0xFF3A241C),
    secondaryDark: Color(0xFFFFB59B),
    tertiaryFixed: Color(0xFF35262A),
    tertiaryInk: Color(0xFFFFC2C9),
    accentSoft: Color(0xFF3A2E12),
    amberInk: Color(0xFFF5C55A),
    warningBg: Color(0xFF33290F),
    statusFreshSoft: Color(0xFF17301F),
    statusFreshInk: Color(0xFF7FD9A6),
    statusSpoiledSoft: Color(0xFF3A1B1D),
    statusSpoiledInk: Color(0xFFFF9BA0),
    statusHalfSoft: Color(0xFF3A2E12),
    errorContainer: Color(0xFF3A1B1D),
    errorInk: Color(0xFFFF9BA0),
  );

  @override
  AppSurfaceColors copyWith({
    Color? bgCanvas,
    Color? bgSurface,
    Color? surfaceContainer,
    Color? surfaceContainerHighest,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? borderSubtle,
    Color? borderDefault,
    Color? shadowBase,
    Color? primarySoft,
    Color? primaryDark,
    Color? secondaryFixed,
    Color? secondaryDark,
    Color? tertiaryFixed,
    Color? tertiaryInk,
    Color? accentSoft,
    Color? amberInk,
    Color? warningBg,
    Color? statusFreshSoft,
    Color? statusFreshInk,
    Color? statusSpoiledSoft,
    Color? statusSpoiledInk,
    Color? statusHalfSoft,
    Color? errorContainer,
    Color? errorInk,
  }) {
    return AppSurfaceColors(
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderDefault: borderDefault ?? this.borderDefault,
      shadowBase: shadowBase ?? this.shadowBase,
      primarySoft: primarySoft ?? this.primarySoft,
      primaryDark: primaryDark ?? this.primaryDark,
      secondaryFixed: secondaryFixed ?? this.secondaryFixed,
      secondaryDark: secondaryDark ?? this.secondaryDark,
      tertiaryFixed: tertiaryFixed ?? this.tertiaryFixed,
      tertiaryInk: tertiaryInk ?? this.tertiaryInk,
      accentSoft: accentSoft ?? this.accentSoft,
      amberInk: amberInk ?? this.amberInk,
      warningBg: warningBg ?? this.warningBg,
      statusFreshSoft: statusFreshSoft ?? this.statusFreshSoft,
      statusFreshInk: statusFreshInk ?? this.statusFreshInk,
      statusSpoiledSoft: statusSpoiledSoft ?? this.statusSpoiledSoft,
      statusSpoiledInk: statusSpoiledInk ?? this.statusSpoiledInk,
      statusHalfSoft: statusHalfSoft ?? this.statusHalfSoft,
      errorContainer: errorContainer ?? this.errorContainer,
      errorInk: errorInk ?? this.errorInk,
    );
  }

  @override
  AppSurfaceColors lerp(ThemeExtension<AppSurfaceColors>? other, double t) {
    if (other is! AppSurfaceColors) return this;
    return t < 0.5 ? this : other;
  }
}

/// Akses palet permukaan/teks sesuai mode tema aktif.
extension AppThemeContext on BuildContext {
  AppSurfaceColors get appColors =>
      Theme.of(this).extension<AppSurfaceColors>() ?? AppSurfaceColors.light;

  /// Gaya teks yang warnanya otomatis mengikuti mode tema aktif.
  AppTextTheme get appText => AppTextTheme(appColors);
}

/// Kumpulan `TextStyle` MeatFresh AI dengan warna teks yang sadar tema.
///
/// Semua getter memakai dasar `AppTextStyles` sehingga ukuran, bobot, dan
/// *letter spacing* identik dengan sebelumnya; hanya warnanya yang mengikuti
/// mode terang/gelap.
class AppTextTheme {
  const AppTextTheme(this.colors);

  final AppSurfaceColors colors;

  TextStyle get headlineLgMobile =>
      AppTextStyles.headlineLgMobile.copyWith(color: colors.textPrimary);
  TextStyle get headlineMd =>
      AppTextStyles.headlineMd.copyWith(color: colors.textPrimary);
  TextStyle get headlineSm =>
      AppTextStyles.headlineSm.copyWith(color: colors.textPrimary);
  TextStyle get bodyLg =>
      AppTextStyles.bodyLg.copyWith(color: colors.textPrimary);
  TextStyle get bodyMd =>
      AppTextStyles.bodyMd.copyWith(color: colors.textPrimary);
  TextStyle get bodySm =>
      AppTextStyles.bodySm.copyWith(color: colors.textPrimary);
  TextStyle get labelLg =>
      AppTextStyles.labelLg.copyWith(color: colors.textPrimary);
  TextStyle get labelMd =>
      AppTextStyles.labelMd.copyWith(color: colors.textPrimary);
  TextStyle get labelSm =>
      AppTextStyles.labelSm.copyWith(color: colors.textPrimary);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    extensions: const [AppSurfaceColors.light],
    scaffoldBackgroundColor: AppColors.bgCanvas,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: AppColors.primarySoft,
      onPrimaryContainer: AppColors.primaryDark,
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: AppColors.secondaryFixed,
      onSecondaryContainer: AppColors.secondaryDark,
      tertiary: AppColors.tertiary,
      onTertiary: AppColors.onTertiary,
      tertiaryContainer: AppColors.tertiaryFixed,
      surface: AppColors.bgSurface,
      onSurface: AppColors.textPrimary,
      error: AppColors.error,
      onError: AppColors.onError,
      errorContainer: AppColors.errorContainer,
    ),
    textTheme: const TextTheme(
      headlineLarge: AppTextStyles.headlineLgMobile,
      headlineMedium: AppTextStyles.headlineMd,
      headlineSmall: AppTextStyles.headlineSm,
      bodyLarge: AppTextStyles.bodyLg,
      bodyMedium: AppTextStyles.bodyMd,
      bodySmall: AppTextStyles.bodySm,
      labelLarge: AppTextStyles.labelLg,
      labelMedium: AppTextStyles.labelMd,
      labelSmall: AppTextStyles.labelSm,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.textPrimary,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.textPrimary,
      contentTextStyle: AppTextStyles.bodySm.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.bgSurface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      titleTextStyle: AppTextStyles.headlineSm,
      contentTextStyle: AppTextStyles.bodySm.copyWith(
        color: AppColors.textSecondary,
      ),
    ),
  );
}

/// Tema **Dark Fresh Meat Culinary**.
///
/// Permukaan hangat gelap (`#141011` kanvas, `#1E181A` kartu) dengan teks
/// terang berkontras tinggi, sementara aksen brand (ruby `#A61D28`, golden
/// amber `#F5B81E`) dan warna status kesegaran tetap terbaca.
ThemeData buildDarkAppTheme() {
  const c = AppSurfaceColors.dark;
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    extensions: const [AppSurfaceColors.dark],
    scaffoldBackgroundColor: c.bgCanvas,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onPrimary,
      primaryContainer: Color(0xFF3A1D22),
      onPrimaryContainer: Color(0xFFFFB3B9),
      secondary: AppColors.secondary,
      onSecondary: AppColors.onSecondary,
      secondaryContainer: Color(0xFF3A241C),
      onSecondaryContainer: Color(0xFFFFB59B),
      tertiary: AppColors.tertiary,
      onTertiary: AppColors.onTertiary,
      tertiaryContainer: Color(0xFF35262A),
      surface: Color(0xFF1E181A),
      onSurface: Color(0xFFF6EDEA),
      error: Color(0xFFE86A70),
      onError: Color(0xFF2A0A0C),
      errorContainer: Color(0xFF3A1B1D),
      outline: Color(0xFF453638),
      outlineVariant: Color(0xFF33282A),
    ),
    textTheme: TextTheme(
      headlineLarge: AppTextStyles.headlineLgMobile.copyWith(color: c.textPrimary),
      headlineMedium: AppTextStyles.headlineMd.copyWith(color: c.textPrimary),
      headlineSmall: AppTextStyles.headlineSm.copyWith(color: c.textPrimary),
      bodyLarge: AppTextStyles.bodyLg.copyWith(color: c.textPrimary),
      bodyMedium: AppTextStyles.bodyMd.copyWith(color: c.textPrimary),
      bodySmall: AppTextStyles.bodySm.copyWith(color: c.textPrimary),
      labelLarge: AppTextStyles.labelLg.copyWith(color: c.textPrimary),
      labelMedium: AppTextStyles.labelMd.copyWith(color: c.textPrimary),
      labelSmall: AppTextStyles.labelSm.copyWith(color: c.textPrimary),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: c.textPrimary,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.surfaceContainerHighest,
      contentTextStyle: AppTextStyles.bodySm.copyWith(color: c.textPrimary),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.bgSurface,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      titleTextStyle: AppTextStyles.headlineSm.copyWith(color: c.textPrimary),
      contentTextStyle: AppTextStyles.bodySm.copyWith(
        color: c.textSecondary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceContainer,
      hintStyle: AppTextStyles.bodySm.copyWith(color: c.textTertiary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: c.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    ),
  );
}
