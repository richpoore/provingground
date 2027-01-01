import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';

/// App-wide theme mode notifier exposed via [AppThemeScope] so Profile &
/// Settings can toggle between System, Light, and Dark modes immediately.
class AppThemeController extends ValueNotifier<ThemeMode> {
  AppThemeController([super.initialMode = ThemeMode.system]);

  AppThemePreference get preference => switch (value) {
    ThemeMode.light => AppThemePreference.light,
    ThemeMode.dark => AppThemePreference.dark,
    ThemeMode.system => AppThemePreference.system,
  };

  void setPreference(AppThemePreference preference) {
    final nextMode = switch (preference) {
      AppThemePreference.light => ThemeMode.light,
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.system => ThemeMode.system,
    };
    if (value != nextMode) {
      value = nextMode;
    }
  }
}

class AppThemeScope extends InheritedNotifier<AppThemeController> {
  const AppThemeScope({
    super.key,
    required AppThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppThemeController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<AppThemeScope>()
        ?.notifier;
  }
}

/// Unified brand colors, typography, and Material 3 themes for Doctrine Discovered.
class AppTheme {
  const AppTheme._();

  // Brand Color Palette
  static const Color background = Color(0xFF0D1522);
  static const Color surface = Color(0xFF162133);
  static const Color surfaceElevated = Color(0xFF1E2C42);
  static const Color textPrimary = Color(0xFFF4F6F9);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color accentGold = Color(0xFFD4A137);
  static const Color accentGoldHighlight = Color(0xFFE6B955);
  static const Color border = Color(0xFF26344A);

  // Asset Paths
  static const String logoMarkAsset = 'assets/images/logo_mark.jpeg';
  static const String logoFullAsset = 'assets/images/logo_full.jpeg';

  // Font Families (loaded in web/index.html with clean fallbacks on all platforms)
  static const String displayFontFamily = 'Merriweather';
  static const String bodyFontFamily = 'Inter';
  static const List<String> _serifFallback = ['Georgia', 'serif'];
  static const List<String> _sansFallback = ['system-ui', 'Roboto', 'sans-serif'];

  /// Clean light theme preserving the original deep navy-slate palette paired
  /// with unified Merriweather + Inter typography.
  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF2E4057),
      brightness: Brightness.light,
    );

    final baseTextTheme = ThemeData.light(useMaterial3: true).textTheme.apply(
      fontFamily: bodyFontFamily,
      fontFamilyFallback: _sansFallback,
      bodyColor: const Color(0xFF1A2330),
      displayColor: const Color(0xFF1A2330),
    );

    TextStyle? serif(TextStyle? style) => style?.copyWith(
      fontFamily: displayFontFamily,
      fontFamilyFallback: _serifFallback,
      color: const Color(0xFF1A2330),
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: serif(baseTextTheme.displayLarge),
      displayMedium: serif(baseTextTheme.displayMedium),
      displaySmall: serif(baseTextTheme.displaySmall),
      headlineLarge: serif(baseTextTheme.headlineLarge),
      headlineMedium: serif(baseTextTheme.headlineMedium),
      headlineSmall: serif(baseTextTheme.headlineSmall),
      titleLarge: serif(baseTextTheme.titleLarge),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      fontFamily: bodyFontFamily,
      fontFamilyFallback: _sansFallback,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: displayFontFamily,
          fontFamilyFallback: _serifFallback,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Color(0xFF1A2330),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.fixed,
      ),
    );
  }

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: accentGold,
      onPrimary: background,
      primaryContainer: surfaceElevated,
      onPrimaryContainer: textPrimary,
      secondary: accentGoldHighlight,
      onSecondary: background,
      secondaryContainer: Color(0xFF1C2B40),
      onSecondaryContainer: textPrimary,
      tertiary: Color(0xFF60A5FA),
      onTertiary: background,
      tertiaryContainer: Color(0xFF1E324D),
      onTertiaryContainer: Color(0xFFE0EEFF),
      error: Color(0xFFF87171),
      onError: Color(0xFF1F0909),
      errorContainer: Color(0xFF451A1A),
      onErrorContainer: Color(0xFFFECACA),
      surface: background,
      onSurface: textPrimary,
      surfaceContainerLowest: Color(0xFF090F1A),
      surfaceContainerLow: Color(0xFF121B2B),
      surfaceContainer: surface,
      surfaceContainerHigh: Color(0xFF1B283D),
      surfaceContainerHighest: surfaceElevated,
      onSurfaceVariant: textMuted,
      outline: Color(0xFF33445E),
      outlineVariant: border,
      shadow: Color(0xFF000000),
      scrim: Color(0xFF000000),
      inverseSurface: textPrimary,
      onInverseSurface: background,
      inversePrimary: Color(0xFF8C6518),
    );

    final baseTextTheme = ThemeData.dark(useMaterial3: true).textTheme.apply(
      fontFamily: bodyFontFamily,
      fontFamilyFallback: _sansFallback,
      bodyColor: textPrimary,
      displayColor: textPrimary,
    );

    TextStyle? serif(TextStyle? style) => style?.copyWith(
      fontFamily: displayFontFamily,
      fontFamilyFallback: _serifFallback,
      color: textPrimary,
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: serif(baseTextTheme.displayLarge),
      displayMedium: serif(baseTextTheme.displayMedium),
      displaySmall: serif(baseTextTheme.displaySmall),
      headlineLarge: serif(baseTextTheme.headlineLarge),
      headlineMedium: serif(baseTextTheme.headlineMedium),
      headlineSmall: serif(baseTextTheme.headlineSmall),
      titleLarge: serif(baseTextTheme.titleLarge),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: background,
      fontFamily: bodyFontFamily,
      fontFamilyFallback: _sansFallback,
      textTheme: textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontFamily: displayFontFamily,
          fontFamilyFallback: _serifFallback,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: border),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        labelStyle: const TextStyle(color: textMuted),
        hintStyle: const TextStyle(color: textMuted),
        prefixIconColor: textMuted,
        suffixIconColor: textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accentGold, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFF87171)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFF87171), width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentGold,
          foregroundColor: background,
          disabledBackgroundColor: border,
          disabledForegroundColor: textMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return accentGoldHighlight.withValues(alpha: 0.25);
            }
            return null;
          }),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentGold,
          foregroundColor: background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentGold,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: surfaceElevated,
        side: const BorderSide(color: border),
        iconTheme: const IconThemeData(color: accentGold),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        indicatorColor: accentGold,
        labelColor: accentGold,
        unselectedLabelColor: textMuted,
        dividerColor: border,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return accentGold;
            }
            return surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return background;
            }
            return textPrimary;
          }),
          side: const WidgetStatePropertyAll(BorderSide(color: border)),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accentGold,
        inactiveTrackColor: border,
        thumbColor: accentGoldHighlight,
        overlayColor: accentGold.withValues(alpha: 0.2),
        valueIndicatorColor: accentGold,
        valueIndicatorTextStyle: const TextStyle(
          color: background,
          fontWeight: FontWeight.bold,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: accentGold,
        linearTrackColor: border,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return background;
          return textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentGold;
          return border;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accentGold;
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(background),
        side: const BorderSide(color: textMuted, width: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: TextStyle(color: textPrimary),
        behavior: SnackBarBehavior.fixed,
      ),
    );
  }
}
