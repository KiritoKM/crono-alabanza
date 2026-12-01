import 'package:flutter/material.dart';

import '../../../domain/models/workload_stats.dart';

@immutable
class WorkloadColors extends ThemeExtension<WorkloadColors> {
  const WorkloadColors({
    required this.freshFg,
    required this.freshBg,
    required this.moderateFg,
    required this.moderateBg,
    required this.overloadedFg,
    required this.overloadedBg,
    required this.specialFg,
    required this.specialBg,
    required this.border,
    required this.surfaceAlt,
  });

  final Color freshFg;
  final Color freshBg;
  final Color moderateFg;
  final Color moderateBg;
  final Color overloadedFg;
  final Color overloadedBg;
  final Color specialFg;
  final Color specialBg;
  final Color border;
  final Color surfaceAlt;

  static const light = WorkloadColors(
    freshFg: Color(0xFF1E7E52),
    freshBg: Color(0xFFEAF7F0),
    moderateFg: Color(0xFF9A6300),
    moderateBg: Color(0xFFFEF6E6),
    overloadedFg: Color(0xFFB9382C),
    overloadedBg: Color(0xFFFDEEEC),
    specialFg: Color(0xFF6B4E71),
    specialBg: Color(0xFFF5EFF6),
    border: Color(0xFFE6E3DC),
    surfaceAlt: Color(0xFFF3F1EC),
  );

  static const dark = WorkloadColors(
    freshFg: Color(0xFF6EE7B7),
    freshBg: Color(0xFF132B21),
    moderateFg: Color(0xFFFCD34D),
    moderateBg: Color(0xFF2E2411),
    overloadedFg: Color(0xFFFCA5A5),
    overloadedBg: Color(0xFF341818),
    specialFg: Color(0xFFD8B4FE),
    specialBg: Color(0xFF2A1F31),
    border: Color(0xFF2D313B),
    surfaceAlt: Color(0xFF23262D),
  );

  Color fgFor(WorkloadLevel level) => switch (level) {
    WorkloadLevel.fresh => freshFg,
    WorkloadLevel.moderate => moderateFg,
    WorkloadLevel.overloaded => overloadedFg,
  };

  Color bgFor(WorkloadLevel level) => switch (level) {
    WorkloadLevel.fresh => freshBg,
    WorkloadLevel.moderate => moderateBg,
    WorkloadLevel.overloaded => overloadedBg,
  };

  @override
  WorkloadColors copyWith({
    Color? freshFg,
    Color? freshBg,
    Color? moderateFg,
    Color? moderateBg,
    Color? overloadedFg,
    Color? overloadedBg,
    Color? specialFg,
    Color? specialBg,
    Color? border,
    Color? surfaceAlt,
  }) {
    return WorkloadColors(
      freshFg: freshFg ?? this.freshFg,
      freshBg: freshBg ?? this.freshBg,
      moderateFg: moderateFg ?? this.moderateFg,
      moderateBg: moderateBg ?? this.moderateBg,
      overloadedFg: overloadedFg ?? this.overloadedFg,
      overloadedBg: overloadedBg ?? this.overloadedBg,
      specialFg: specialFg ?? this.specialFg,
      specialBg: specialBg ?? this.specialBg,
      border: border ?? this.border,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
    );
  }

  @override
  WorkloadColors lerp(ThemeExtension<WorkloadColors>? other, double t) {
    if (other is! WorkloadColors) return this;
    return WorkloadColors(
      freshFg: Color.lerp(freshFg, other.freshFg, t) ?? freshFg,
      freshBg: Color.lerp(freshBg, other.freshBg, t) ?? freshBg,
      moderateFg: Color.lerp(moderateFg, other.moderateFg, t) ?? moderateFg,
      moderateBg: Color.lerp(moderateBg, other.moderateBg, t) ?? moderateBg,
      overloadedFg:
          Color.lerp(overloadedFg, other.overloadedFg, t) ?? overloadedFg,
      overloadedBg:
          Color.lerp(overloadedBg, other.overloadedBg, t) ?? overloadedBg,
      specialFg: Color.lerp(specialFg, other.specialFg, t) ?? specialFg,
      specialBg: Color.lerp(specialBg, other.specialBg, t) ?? specialBg,
      border: Color.lerp(border, other.border, t) ?? border,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t) ?? surfaceAlt,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static const Color _lightCanvas = Color(0xFFFAF9F7);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightInk = Color(0xFF18181B);
  static const Color _lightSecondary = Color(0xFF63636B);
  static const Color _lightAccent = Color(0xFF2D4A7C);
  static const Color _lightAccentSoft = Color(0xFFEBF0F8);
  static const Color _lightBorder = Color(0xFFE6E3DC);

  static const Color _darkCanvas = Color(0xFF121316);
  static const Color _darkSurface = Color(0xFF1A1C21);
  static const Color _darkInk = Color(0xFFF4F4F5);
  static const Color _darkSecondary = Color(0xFFA1A1AA);
  static const Color _darkAccent = Color(0xFF7CA0DC);
  static const Color _darkAccentSoft = Color(0xFF1E2A3E);
  static const Color _darkBorder = Color(0xFF2D313B);

  static ThemeData light() => _buildTheme(
    brightness: Brightness.light,
    canvas: _lightCanvas,
    surface: _lightSurface,
    ink: _lightInk,
    secondary: _lightSecondary,
    accent: _lightAccent,
    accentSoft: _lightAccentSoft,
    border: _lightBorder,
    workloadColors: WorkloadColors.light,
  );

  static ThemeData dark() => _buildTheme(
    brightness: Brightness.dark,
    canvas: _darkCanvas,
    surface: _darkSurface,
    ink: _darkInk,
    secondary: _darkSecondary,
    accent: _darkAccent,
    accentSoft: _darkAccentSoft,
    border: _darkBorder,
    workloadColors: WorkloadColors.dark,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color canvas,
    required Color surface,
    required Color ink,
    required Color secondary,
    required Color accent,
    required Color accentSoft,
    required Color border,
    required WorkloadColors workloadColors,
  }) {
    final isLight = brightness == Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: isLight ? Colors.white : const Color(0xFF0E1726),
      primaryContainer: accentSoft,
      onPrimaryContainer: accent,
      secondary: secondary,
      onSecondary: surface,
      secondaryContainer: workloadColors.surfaceAlt,
      onSecondaryContainer: ink,
      error: workloadColors.overloadedFg,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: secondary,
      outline: border,
      outlineVariant: border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: canvas,
      dividerColor: border,
      extensions: <ThemeExtension<dynamic>>[workloadColors],
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accentSoft,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? accent : secondary,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accent : secondary,
            size: 22,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: accentSoft,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        labelStyle: TextStyle(fontSize: 13, color: ink),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: isLight ? Colors.white : const Color(0xFF0E1726),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: border),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    );
  }
}

extension ThemeBuildContextX on BuildContext {
  WorkloadColors get workloadColors =>
      Theme.of(this).extension<WorkloadColors>() ?? WorkloadColors.light;
}
