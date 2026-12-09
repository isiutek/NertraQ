import 'package:flutter/material.dart';

import 'tokens.dart';

/// Tema NetraQ untuk mode terang dan gelap.
abstract final class NetraTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: NetraColors.accentLight,
      brightness: Brightness.light,
    ).copyWith(
      primary: NetraColors.accentLight,
      surface: NetraColors.stone50,
      onSurface: NetraColors.stone900,
      onSurfaceVariant: NetraColors.stone600,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: NetraColors.stone100,
      surfaceContainer: NetraColors.stone100,
      surfaceContainerHigh: NetraColors.stone200,
      surfaceContainerHighest: NetraColors.stone200,
      outline: NetraColors.stone400,
      outlineVariant: NetraColors.stone200,
      error: NetraColors.criticalLight,
    );
    return _base(scheme, NetraStatusColors.light);
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: NetraColors.accentDark,
      brightness: Brightness.dark,
    ).copyWith(
      primary: NetraColors.accentDark,
      onPrimary: NetraColors.stone950,
      surface: NetraColors.stone950,
      onSurface: NetraColors.stone100,
      onSurfaceVariant: NetraColors.stone400,
      surfaceContainerLowest: NetraColors.stone950,
      surfaceContainerLow: NetraColors.stone900,
      surfaceContainer: NetraColors.stone900,
      surfaceContainerHigh: NetraColors.stone800,
      surfaceContainerHighest: NetraColors.stone800,
      outline: NetraColors.stone600,
      outlineVariant: NetraColors.stone800,
      error: NetraColors.criticalDark,
    );
    return _base(scheme, NetraStatusColors.dark);
  }

  static ThemeData _base(ColorScheme scheme, NetraStatusColors status) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: [status],
    );
    final text = base.textTheme;
    return base.copyWith(
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium
            ?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.5),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        labelSmall: text.labelSmall?.copyWith(letterSpacing: 0.2),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      dividerTheme: DividerThemeData(
          color: scheme.outlineVariant, thickness: 1, space: 1),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NetraRadius.card)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(NetraRadius.control)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
    );
  }
}
