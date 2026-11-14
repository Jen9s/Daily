import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// "Warm Cream" palette — soft, friendly, cozy.
/// cream #F8F4EF · sand #EFE3D8 · terracotta #D99C79 · cocoa #514740
abstract final class DailyColors {
  static const cream = Color(0xFFF8F4EF);
  static const card = Color(0xFFFFFDFA);
  static const sand = Color(0xFFEFE3D8);
  static const terracotta = Color(0xFFD99C79);
  static const terracottaDark = Color(0xFFB5714C);
  static const terracottaSoft = Color(0xFFF6E3D6);
  static const cocoa = Color(0xFF514740);
  static const cocoaMuted = Color(0xFF8A7B70);
  static const outline = Color(0xFFCDBFB3);
  static const outlineSoft = Color(0xFFECE2D8);
  static const error = Color(0xFFB4533C);

  // Dark variant.
  static const darkBg = Color(0xFF2A2420);
  static const darkCard = Color(0xFF352E29);
  static const darkSurface2 = Color(0xFF433A33);
  static const darkOn = Color(0xFFF3EAE1);
  static const darkOnMuted = Color(0xFFC2B3A6);
  static const darkTerraSoft = Color(0xFF5A4336);
}

/// Extra semantic colors not covered by [ColorScheme].
@immutable
class DailyPalette extends ThemeExtension<DailyPalette> {
  const DailyPalette({
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.accentText,
    required this.muted,
    required this.track,
  });

  /// Terracotta highlight: selected day, progress, checks, FAB.
  final Color accent;
  final Color onAccent;

  /// Soft terracotta tint: today marker, selected chips, nav indicator.
  final Color accentSoft;

  /// Terracotta dark enough for text.
  final Color accentText;
  final Color muted;

  /// Progress bar track.
  final Color track;

  static const light = DailyPalette(
    accent: DailyColors.terracotta,
    onAccent: Colors.white,
    accentSoft: DailyColors.terracottaSoft,
    accentText: DailyColors.terracottaDark,
    muted: DailyColors.cocoaMuted,
    track: DailyColors.sand,
  );

  static const dark = DailyPalette(
    accent: DailyColors.terracotta,
    onAccent: DailyColors.darkBg,
    accentSoft: DailyColors.darkTerraSoft,
    accentText: Color(0xFFE8B495),
    muted: DailyColors.darkOnMuted,
    track: Color(0xFF4A3F37),
  );

  @override
  DailyPalette copyWith({Color? accent, Color? onAccent, Color? accentSoft, Color? accentText, Color? muted, Color? track}) =>
      DailyPalette(
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        accentSoft: accentSoft ?? this.accentSoft,
        accentText: accentText ?? this.accentText,
        muted: muted ?? this.muted,
        track: track ?? this.track,
      );

  @override
  DailyPalette lerp(DailyPalette? other, double t) {
    if (other == null) return this;
    return DailyPalette(
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      track: Color.lerp(track, other.track, t)!,
    );
  }
}

extension DailyThemeX on BuildContext {
  DailyPalette get palette => Theme.of(this).extension<DailyPalette>()!;
}

abstract final class AppTheme {
  static const cardRadius = 22.0;
  static const fieldRadius = 14.0;

  static ThemeData light() => _build(
        brightness: Brightness.light,
        scheme: const ColorScheme(
          brightness: Brightness.light,
          primary: DailyColors.cocoa,
          onPrimary: Color(0xFFFBF7F2),
          primaryContainer: DailyColors.sand,
          onPrimaryContainer: DailyColors.cocoa,
          secondary: DailyColors.terracotta,
          onSecondary: Colors.white,
          secondaryContainer: DailyColors.terracottaSoft,
          onSecondaryContainer: DailyColors.terracottaDark,
          tertiary: DailyColors.terracottaDark,
          onTertiary: Colors.white,
          error: DailyColors.error,
          onError: Colors.white,
          surface: DailyColors.cream,
          onSurface: DailyColors.cocoa,
          onSurfaceVariant: DailyColors.cocoaMuted,
          surfaceContainerLowest: DailyColors.card,
          surfaceContainerLow: DailyColors.card,
          surfaceContainer: DailyColors.card,
          surfaceContainerHigh: DailyColors.sand,
          surfaceContainerHighest: DailyColors.sand,
          outline: DailyColors.outline,
          outlineVariant: DailyColors.outlineSoft,
          shadow: Color(0x1A514740),
        ),
        palette: DailyPalette.light,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        scheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: DailyColors.sand,
          onPrimary: Color(0xFF3A312B),
          primaryContainer: Color(0xFF4A3F37),
          onPrimaryContainer: DailyColors.darkOn,
          secondary: DailyColors.terracotta,
          onSecondary: DailyColors.darkBg,
          secondaryContainer: DailyColors.darkTerraSoft,
          onSecondaryContainer: Color(0xFFE8B495),
          tertiary: Color(0xFFE8B495),
          onTertiary: DailyColors.darkBg,
          error: Color(0xFFF0A08A),
          onError: Color(0xFF3A1A10),
          surface: DailyColors.darkBg,
          onSurface: DailyColors.darkOn,
          onSurfaceVariant: DailyColors.darkOnMuted,
          surfaceContainerLowest: DailyColors.darkCard,
          surfaceContainerLow: DailyColors.darkCard,
          surfaceContainer: DailyColors.darkCard,
          surfaceContainerHigh: DailyColors.darkSurface2,
          surfaceContainerHighest: DailyColors.darkSurface2,
          outline: Color(0xFF75675C),
          outlineVariant: Color(0xFF4A3F37),
          shadow: Color(0x4D000000),
        ),
        palette: DailyPalette.dark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme scheme,
    required DailyPalette palette,
  }) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness);
    final text = GoogleFonts.nunitoTextTheme(base.textTheme).apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final bold = text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(fieldRadius),
      borderSide: BorderSide(color: scheme.outlineVariant, width: 1.5),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: bold,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: bold.titleLarge?.copyWith(fontSize: 24),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 14),
        shadowColor: scheme.shadow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: const StadiumBorder(),
          textStyle: bold.labelLarge,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.accentText,
          shape: const StadiumBorder(),
          textStyle: bold.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(shape: const StadiumBorder(), textStyle: bold.labelLarge),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        elevation: 3,
        shape: const StadiumBorder(),
        extendedTextStyle: bold.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        indicatorColor: palette.accentSoft,
        elevation: 3,
        shadowColor: scheme.shadow,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => bold.labelSmall?.copyWith(
            fontSize: 11,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
            color: s.contains(WidgetState.selected) ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? palette.accentText : scheme.onSurfaceVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: fieldBorder,
        enabledBorder: fieldBorder,
        focusedBorder: fieldBorder.copyWith(borderSide: BorderSide(color: palette.accent, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      // Rounded dropdown menus (popups) everywhere.
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainer),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        todayBorder: BorderSide(color: palette.accent),
        dayShape: const WidgetStatePropertyAll(CircleBorder()),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? palette.accent : null),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.accent,
        inactiveTrackColor: palette.track,
        thumbColor: palette.accent,
        trackHeight: 8,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.accent,
        linearTrackColor: palette.track,
        linearMinHeight: 10,
        borderRadius: BorderRadius.circular(99),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        selectedColor: palette.accent,
        side: BorderSide(color: scheme.outlineVariant),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
