import 'package:flutter/material.dart';

import 'ink_landscape.dart';
import 'tokens.dart';

class SuiyiTypography extends StatelessWidget {
  const SuiyiTypography({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final scale = (1 + (media.size.width - 360) / 3600).clamp(1.0, 1.22);
    return MediaQuery(
      data: media.copyWith(
        textScaler: _WindowTextScaler(media.textScaler, scale),
      ),
      child: child,
    );
  }
}

class _WindowTextScaler extends TextScaler {
  const _WindowTextScaler(this.system, this.windowScale);

  final TextScaler system;
  final double windowScale;

  @override
  double scale(double fontSize) => system.scale(fontSize * windowScale);

  @override
  double get textScaleFactor => scale(16) / 16;

  @override
  bool operator ==(Object other) =>
      other is _WindowTextScaler &&
      other.system == system &&
      other.windowScale == windowScale;

  @override
  int get hashCode => Object.hash(system, windowScale);
}

abstract final class SuiyiTheme {
  static const ink = Color(0xFF302B24);
  static const mutedInk = Color(0xFF655F52);
  static const paper = Color(0xFFFAF6EA);
  static const panel = Color(0xFFFFFDF6);
  static const rule = Color(0xFFDCD1B9);
  static const accent = Color(0xFFA33522);
  static const trigrams = 'packages/suiyi_ui/Suiyi Trigrams';
  static const fallback = [
    trigrams,
    'Microsoft YaHei',
    'PingFang SC',
    'Noto Sans CJK SC',
    'Noto Sans SC',
    'sans-serif',
  ];
  static const secondary = Color(0xff365f53);
  static const forest = Color(0xFF20483F);
  static const fontFamily = 'packages/suiyi_ui/KingHwa Old Song';
  static const _tabularFigures = [FontFeature.tabularFigures()];

  /// Default day theme: "山水书目".
  static final ThemeData light = build();

  /// Companion dark theme for dynamic skinning verification: "月夜".
  static final ThemeData night = build(brightness: Brightness.dark);

  static ThemeData build({
    Brightness brightness = Brightness.light,
    String fontFamily = SuiyiTheme.fontFamily,
    SuiyiPalette? palette,
  }) {
    final isDark = brightness == Brightness.dark;
    final p = palette ?? (isDark ? SuiyiPalette.night : SuiyiPalette.light);
    final colors = ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: p.accent,
      surface: p.paper,
      onSurface: p.ink,
      onSurfaceVariant: p.mutedInk,
      primary: p.accent,
      onPrimary: isDark ? const Color(0xFF28120E) : Colors.white,
      primaryContainer: p.cinnabarWash,
      onPrimaryContainer: isDark
          ? const Color(0xFFFAD8CF)
          : const Color(0xFF682D23),
      secondary: p.secondary,
      onSecondary: isDark ? const Color(0xFF0E2620) : Colors.white,
      secondaryContainer: p.jadeWash,
      onSecondaryContainer: isDark ? const Color(0xFFD2EFE6) : p.forest,
      surfaceContainerLowest: p.panel,
      surfaceContainerLow: p.wash,
      surfaceContainer: isDark
          ? const Color(0xFF263542)
          : const Color(0xFFF0EAD9),
      surfaceContainerHigh: isDark
          ? const Color(0xFF2C3D4C)
          : const Color(0xFFECE3CE),
      surfaceContainerHighest: isDark
          ? const Color(0xFF334657)
          : const Color(0xFFE8DFC9),
      outline: isDark ? const Color(0xFF6E7F8E) : const Color(0xFF91846D),
      outlineVariant: p.rule,
    );
    final base = ThemeData(
      brightness: brightness,
      colorScheme: colors,
      fontFamily: fontFamily,
      fontFamilyFallback: fallback,
      scaffoldBackgroundColor: p.paper,
    );
    final defaults = base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink);
    final text = defaults.copyWith(
      headlineMedium: defaults.headlineMedium!.copyWith(
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 1.22,
      ),
      headlineSmall: defaults.headlineSmall!.copyWith(
        fontSize: 25,
        fontWeight: FontWeight.w700,
        height: 1.24,
      ),
      titleLarge: defaults.titleLarge!.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        fontFeatures: _tabularFigures,
      ),
      titleMedium: defaults.titleMedium!.copyWith(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        fontFeatures: _tabularFigures,
      ),
      bodyLarge: defaults.bodyLarge!.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.38,
        letterSpacing: 0,
        fontFeatures: _tabularFigures,
      ),
      bodyMedium: defaults.bodyMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.38,
        letterSpacing: 0,
        fontFeatures: _tabularFigures,
      ),
      bodySmall: defaults.bodySmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
        letterSpacing: 0,
        fontFeatures: _tabularFigures,
      ),
      labelLarge: defaults.labelLarge!.copyWith(fontSize: 16, letterSpacing: 0),
      labelMedium: defaults.labelMedium!.copyWith(
        fontSize: 14,
        letterSpacing: 0,
      ),
      labelSmall: defaults.labelSmall!.copyWith(fontSize: 13, letterSpacing: 0),
    );
    const controlShape = RoundedRectangleBorder(
      borderRadius: SuiyiMetrics.controlRadius,
    );
    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: SuiyiMetrics.controlRadius,
          borderSide: BorderSide(color: color, width: width),
        );
    const controlMinimum = SuiyiMetrics.tapTarget;
    final folioShape = FolioBorder.fromPalette(p);

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[p],
      textTheme: text,
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(SuiyiMetrics.tapTarget),
        ),
      ),
      primaryColor: p.accent,
      cardColor: p.panel,
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(4),
        ),
        textStyle: text.bodySmall?.copyWith(color: p.paper),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.accent,
        foregroundColor: isDark ? colors.onPrimary : p.panel,
        elevation: 1,
        shape: controlShape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: controlShape.copyWith(side: BorderSide(color: p.rule)),
        elevation: 3,
      ),
      chipTheme: ChipThemeData(
        shape: controlShape,
        backgroundColor: p.panel,
        selectedColor: colors.secondaryContainer,
        side: BorderSide(color: p.rule),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.accent,
        unselectedLabelColor: p.mutedInk,
        indicatorColor: p.accent,
        dividerColor: p.rule,
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: colors.primary,
        selectionColor: colors.primaryContainer,
        selectionHandleColor: colors.primary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.paper,
        toolbarHeight: 76,
        elevation: 0,
        shape: MountainEdge.fromPalette(p),
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(letterSpacing: 1.2),
      ),
      cardTheme: CardThemeData(
        color: p.panel,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: folioShape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.panel,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        hintStyle: TextStyle(color: p.mutedInk),
        border: inputBorder(p.rule),
        enabledBorder: inputBorder(p.rule),
        focusedBorder: inputBorder(p.accent, 2),
        errorBorder: inputBorder(colors.error),
        focusedErrorBorder: inputBorder(colors.error, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: controlMinimum,
          shape: controlShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: controlMinimum,
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: controlMinimum,
          shape: controlShape,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: controlMinimum,
          shape: controlShape,
          elevation: 0,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(shape: controlShape),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: SuiyiMetrics.navigationHeight,
        backgroundColor: p.panel,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.primaryContainer,
        indicatorShape: controlShape,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? p.accent : p.mutedInk,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            color: states.contains(WidgetState.selected) ? p.accent : p.mutedInk,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.rule, thickness: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: p.panel,
        surfaceTintColor: Colors.transparent,
        shape: folioShape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.panel,
        modalBackgroundColor: p.panel,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: SuiyiMetrics.sheetRadius,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? colors.surfaceContainerHighest : p.forest,
        contentTextStyle: text.bodyMedium?.copyWith(
          color: isDark ? p.ink : Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
