import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'theme_controller.dart';

/// Совместимый фасад для планировщика.
/// Все реальные значения палитры находятся в app_theme.dart.
class PlannerStyles {
  PlannerStyles._();

  static bool get isDark => themeController.isDark;

  static Color get background =>
      isDark ? AppTheme.darkBackground : AppTheme.lightBackground;
  static Color get surface =>
      isDark ? AppTheme.darkSurface : AppTheme.lightSurface;
  static Color get surfaceAlt =>
      isDark ? AppTheme.darkSurfaceAlt : AppTheme.lightSurfaceAlt;
  static Color get surfaceMuted =>
      isDark ? AppTheme.darkSurfaceMuted : AppTheme.lightSurfaceMuted;
  static Color get border =>
      isDark ? AppTheme.darkBorder : AppTheme.lightBorder;
  static Color get borderStrong =>
      isDark ? AppTheme.darkBorderStrong : AppTheme.lightBorderStrong;
  static Color get text => isDark ? AppTheme.darkText : AppTheme.lightText;
  static Color get textSecondary =>
      isDark ? AppTheme.darkSecondary : AppTheme.lightSecondary;
  static Color get textMuted =>
      isDark ? AppTheme.darkMuted : AppTheme.lightMuted;
  static Color get accent => isDark ? AppTheme.darkAccent : AppTheme.accent;
  static Color get onAccent =>
      isDark ? AppTheme.darkOnAccent : AppTheme.onAccent;
  static Color get success =>
      isDark ? AppTheme.success : AppTheme.lightSuccess;

  static Color get ownerKora => AppTheme.ownerKora;
  static Color get ownerYukich => AppTheme.ownerYukich;
  static Color get ownerCommon => AppTheme.ownerCommon;

  static Color get danger => AppTheme.danger;
  static Color get neutralIcon => isDark
      ? AppTheme.darkSecondary
      : AppTheme.neutralIcon;
}
