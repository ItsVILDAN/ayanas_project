import 'package:flutter/material.dart';

/// StudyFlow design system: Flat Design + micro-interactions.
///
/// Colours are explicit tokens (not seed-generated) so the app matches the
/// design file exactly. Status colours live in [StatusColors]; status is
/// never conveyed by colour alone — widgets pair it with an icon and a word.
abstract final class AppTheme {
  static const fontFamily = 'PlusJakartaSans';

  /// Quick feedback (taps, toggles) and content changes.
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 250);

  static const _seed = Color(0xFF4F46E5);

  static ThemeData light() => _build(_lightScheme, StatusColors.light);
  static ThemeData dark() => _build(_darkScheme, StatusColors.dark);

  // Material 3 scheme generated from the brand indigo, then pinned to the
  // exact design tokens so every role matches the design file.
  static final _lightScheme =
      ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.light,
      ).copyWith(
        brightness: Brightness.light,
        primary: Color(0xFF4F46E5),
        onPrimary: Color(0xFFFFFFFF),
        primaryContainer: Color(0xFFE0E7FF),
        onPrimaryContainer: Color(0xFF312E81),
        secondary: Color(0xFF4F46E5),
        onSecondary: Color(0xFFFFFFFF),
        secondaryContainer: Color(0xFFE0E7FF),
        onSecondaryContainer: Color(0xFF312E81),
        tertiary: Color(0xFFEA580C),
        onTertiary: Color(0xFF000000),
        tertiaryContainer: Color(0xFFFFEDD5),
        onTertiaryContainer: Color(0xFF9A3412),
        error: Color(0xFFDC2626),
        onError: Color(0xFFFFFFFF),
        errorContainer: Color(0xFFFEE2E2),
        onErrorContainer: Color(0xFF991B1B),
        surface: Color(0xFFF5F7FF),
        onSurface: Color(0xFF1E1B4B),
        onSurfaceVariant: Color(0xFF475569),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFFFFFFF),
        surfaceContainer: Color(0xFFEEF2FF),
        surfaceContainerHigh: Color(0xFFE8ECFB),
        surfaceContainerHighest: Color(0xFFE0E7FF),
        outline: Color(0xFF94A3B8),
        outlineVariant: Color(0xFFE0E7FF),
        inverseSurface: Color(0xFF1E1B4B),
        onInverseSurface: Color(0xFFE0E7FF),
        inversePrimary: Color(0xFFA5B4FC),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
      );

  static final _darkScheme =
      ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: Brightness.dark,
      ).copyWith(
        brightness: Brightness.dark,
        primary: Color(0xFFA5B4FC),
        onPrimary: Color(0xFF1E1B4B),
        primaryContainer: Color(0xFF312E81),
        onPrimaryContainer: Color(0xFFE0E7FF),
        secondary: Color(0xFFA5B4FC),
        onSecondary: Color(0xFF1E1B4B),
        secondaryContainer: Color(0xFF312E81),
        onSecondaryContainer: Color(0xFFE0E7FF),
        tertiary: Color(0xFFFB923C),
        onTertiary: Color(0xFF000000),
        tertiaryContainer: Color(0xFF431407),
        onTertiaryContainer: Color(0xFFFDBA74),
        error: Color(0xFFF87171),
        onError: Color(0xFF000000),
        errorContainer: Color(0xFF3B1219),
        onErrorContainer: Color(0xFFFCA5A5),
        surface: Color(0xFF0E1024),
        onSurface: Color(0xFFE0E7FF),
        onSurfaceVariant: Color(0xFFA3AACB),
        surfaceContainerLowest: Color(0xFF0B0D1E),
        surfaceContainerLow: Color(0xFF181B35),
        surfaceContainer: Color(0xFF1D2140),
        surfaceContainerHigh: Color(0xFF252A4D),
        surfaceContainerHighest: Color(0xFF2E3360),
        outline: Color(0xFF6B7399),
        outlineVariant: Color(0xFF2E3360),
        inverseSurface: Color(0xFFE0E7FF),
        onInverseSurface: Color(0xFF1E1B4B),
        inversePrimary: Color(0xFF4F46E5),
        shadow: Color(0xFF000000),
        scrim: Color(0xFF000000),
      );

  static TextTheme _text(ColorScheme s) {
    TextStyle t(double size, FontWeight w, {double? height, double? ls}) =>
        TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: w,
          height: height,
          letterSpacing: ls,
          color: s.onSurface,
        );
    return TextTheme(
      displaySmall: t(36, FontWeight.w800, ls: -0.5),
      headlineMedium: t(28, FontWeight.w800, ls: -0.3),
      headlineSmall: t(26, FontWeight.w800, ls: -0.2),
      titleLarge: t(22, FontWeight.w800),
      titleMedium: t(18, FontWeight.w700),
      titleSmall: t(16, FontWeight.w600),
      bodyLarge: t(16, FontWeight.w400, height: 1.5),
      bodyMedium: t(14, FontWeight.w400, height: 1.45),
      bodySmall: t(13, FontWeight.w400, height: 1.4),
      labelLarge: t(15, FontWeight.w700),
      labelMedium: t(13, FontWeight.w600),
      labelSmall: t(12, FontWeight.w600),
    ).apply(bodyColor: s.onSurface, displayColor: s.onSurface);
  }

  static ThemeData _build(ColorScheme s, StatusColors status) {
    final text = _text(s);
    final radius12 = BorderRadius.circular(12);
    final radius14 = BorderRadius.circular(14);
    final radius16 = BorderRadius.circular(16);

    OutlineInputBorder field(Color c, [double w = 1.5]) => OutlineInputBorder(
      borderRadius: radius12,
      borderSide: BorderSide(color: c, width: w),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: s,
      fontFamily: fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: s.surface,
      extensions: [status],
      // Flat design: no elevation shadows anywhere.
      appBarTheme: AppBarTheme(
        backgroundColor: s.surface,
        foregroundColor: s.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: s.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: radius16,
          side: BorderSide(color: s.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: radius14),
          textStyle: text.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          foregroundColor: s.primary,
          side: BorderSide(color: s.primary, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: radius14),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(borderRadius: radius12),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: s.primary,
        foregroundColor: s.onPrimary,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        extendedTextStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: radius16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.surfaceContainerLowest,
        elevation: 0,
        height: 72,
        indicatorColor: s.primaryContainer,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelSmall!.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? s.primary
                : s.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? s.primary
                : s.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: s.surfaceContainerLowest,
        indicatorColor: s.primaryContainer,
        selectedIconTheme: IconThemeData(color: s.primary),
        unselectedIconTheme: IconThemeData(color: s.onSurfaceVariant),
        selectedLabelTextStyle: text.labelSmall!.copyWith(
          color: s.primary,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: text.labelSmall!.copyWith(
          color: s.onSurfaceVariant,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.surfaceContainerLowest,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        hintStyle: text.bodyLarge!.copyWith(color: s.onSurfaceVariant),
        border: field(status.fieldBorder),
        enabledBorder: field(status.fieldBorder),
        focusedBorder: field(s.primary, 2),
        errorBorder: field(s.error),
        focusedErrorBorder: field(s.error, 2),
        errorStyle: text.labelMedium!.copyWith(color: s.error),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: status.fieldBorder),
        backgroundColor: s.surfaceContainerLowest,
        selectedColor: s.primary,
        labelStyle: text.labelMedium!.copyWith(fontSize: 14),
        padding: const EdgeInsets.symmetric(horizontal: 6),
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: text.labelMedium,
          selectedBackgroundColor: s.primaryContainer,
          selectedForegroundColor: s.onPrimaryContainer,
          side: BorderSide(color: status.fieldBorder),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius12),
        backgroundColor: s.inverseSurface,
        contentTextStyle: text.bodyMedium!.copyWith(color: s.onInverseSurface),
      ),
      dividerTheme: DividerThemeData(color: s.outlineVariant, space: 1),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        titleTextStyle: text.titleSmall,
        subtitleTextStyle: text.bodySmall!.copyWith(color: s.onSurfaceVariant),
        iconColor: s.onSurfaceVariant,
        minVerticalPadding: 12,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surfaceContainerLow,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: text.titleLarge,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.primary,
        linearTrackColor: s.primaryContainer,
        circularTrackColor: s.primaryContainer,
      ),
    );
  }
}

/// Status colours from the design system. Each pairs a container with a
/// readable foreground (≥ 4.5:1) for chips and banners.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.success,
    required this.onSuccess,
    required this.onSwatch,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.fieldBorder,
    required this.hero,
    required this.onHero,
    required this.heroTrack,
  });

  final Color success;

  /// Foreground on [success] (e.g. the tick in a completed checkbox).
  final Color onSuccess;

  /// Foreground on a subject colour swatch.
  final Color onSwatch;
  final Color successContainer;
  final Color onSuccessContainer;

  /// Border for inputs, chips and secondary buttons.
  final Color fieldBorder;

  /// Progress card on the dashboard.
  final Color hero;
  final Color onHero;
  final Color heroTrack;

  static const light = StatusColors(
    success: Color(0xFF047857),
    onSuccess: Color(0xFFFFFFFF),
    onSwatch: Color(0xFFFFFFFF),
    successContainer: Color(0xFFD1FAE5),
    onSuccessContainer: Color(0xFF065F46),
    fieldBorder: Color(0xFFC7D2FE),
    hero: Color(0xFF4F46E5),
    onHero: Color(0xFFFFFFFF),
    heroTrack: Color(0xFF6366F1),
  );

  static const dark = StatusColors(
    success: Color(0xFF34D399),
    onSuccess: Color(0xFF052E22),
    onSwatch: Color(0xFFFFFFFF),
    successContainer: Color(0xFF052E22),
    onSuccessContainer: Color(0xFF6EE7B7),
    fieldBorder: Color(0xFF3A4070),
    hero: Color(0xFF312E81),
    onHero: Color(0xFFFFFFFF),
    heroTrack: Color(0xFF4338CA),
  );

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>() ?? light;

  @override
  StatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? onSwatch,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? fieldBorder,
    Color? hero,
    Color? onHero,
    Color? heroTrack,
  }) => StatusColors(
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    onSwatch: onSwatch ?? this.onSwatch,
    successContainer: successContainer ?? this.successContainer,
    onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
    fieldBorder: fieldBorder ?? this.fieldBorder,
    hero: hero ?? this.hero,
    onHero: onHero ?? this.onHero,
    heroTrack: heroTrack ?? this.heroTrack,
  );

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      onSwatch: Color.lerp(onSwatch, other.onSwatch, t)!,
      successContainer: Color.lerp(
        successContainer,
        other.successContainer,
        t,
      )!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      fieldBorder: Color.lerp(fieldBorder, other.fieldBorder, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      heroTrack: Color.lerp(heroTrack, other.heroTrack, t)!,
    );
  }
}
