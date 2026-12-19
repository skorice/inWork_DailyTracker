import 'package:flutter/material.dart';

/// Единый источник цветов всего приложения.
/// Чтобы изменить палитру, достаточно менять значения в этом файле.
class AppTheme {
  AppTheme._();

  // ---------------------------------------------------------------------------
  // Акценты
  // ---------------------------------------------------------------------------
  static const Color accent = Color(0xFFE5A1B5); // Sakura
  static const Color darkAccent = Color(0xFFB8ACFF); // прежний лавандовый
  static const Color onAccent = Color(0xFF593545);
  static const Color darkOnAccent = Color(0xFF181622);

  // ---------------------------------------------------------------------------
  // Светлая тема — Sakura
  // ---------------------------------------------------------------------------
  static const Color lightBackground = Color(0xFFFFF6F8);
  static const Color lightSurface = Color(0xFFFFFCFD);
  static const Color lightSurfaceAlt = Color(0xFFFCEBF0);
  static const Color lightSurfaceMuted = Color(0xFFF9E5EB);
  static const Color lightBorder = Color(0xFFF0DCE3);
  static const Color lightBorderStrong = Color(0xFFE7C8D3);
  static const Color lightText = Color(0xFF634653);
  static const Color lightSecondary = Color(0xFF987786);
  static const Color lightMuted = Color(0xFFB08D9C);

  // ---------------------------------------------------------------------------
  // Тёмная тема — прежняя палитра
  // ---------------------------------------------------------------------------
  static const Color darkBackground = Color(0xFF101116);
  static const Color darkSurface = Color(0xFF191A22);
  static const Color darkSurfaceAlt = Color(0xFF20212A);
  static const Color darkSurfaceMuted = Color(0xFF25262F);
  static const Color darkBorder = Color(0xFF2D2E39);
  static const Color darkBorderStrong = Color(0xFF353641);
  static const Color darkText = Color(0xFFD6D6E0);
  static const Color darkSecondary = Color(0xFF9B9BAA);
  static const Color darkMuted = Color(0xFF858594);

  // ---------------------------------------------------------------------------
  // Семантические цвета и палитра задач
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF78DCCB);
  static const Color lightSuccess = Color(0xFF4F9B83);
  static const Color danger = Color(0xFFE57383);
  static const Color warning = Color(0xFFFFB86B);
  static const Color info = Color(0xFF83B8E8);

  static const Color defaultTaskColor = Color(0xFFE5A1B5);
  static const Color taskPink = Color(0xFFE99AB8);
  static const Color taskPeach = Color(0xFFF2B58B);
  static const Color taskMint = Color(0xFF80CDBD);
  static const Color taskSky = Color(0xFF83B8E8);
  static const Color taskLavender = Color(0xFFD5A6C8);

  // Цвета владельцев задач — теперь не синий/фиолетовый.
  static const Color ownerKora = Color(0xFFE99AB8);
  static const Color ownerYukich = Color(0xFFF2B58B);
  static const Color ownerCommon = Color(0xFFB98DA8);

  // Дополнительные оттенки календаря и нейтральные элементы.
  static const Color calendarDayText = Color(0xFF634653);
  static const Color calendarMuted = Color(0xFFB08D9C);
  static const Color calendarTodayBorder = Color(0xFFE5A1B5);
  static const Color darkCalendarTodayBorder = Color(0xFFB8ACFF);
  static const Color dangerText = Color(0xFFE57383);
  static const Color neutralIcon = Color(0xFFB8A2AD);
  static const Color neutralLight = Color(0xFFF5E9ED);
  static const Color neutralDark = Color(0xFF25262F);
  static const Color transparent = Colors.transparent;
  static const Color white = Colors.white;
  static const Color white24 = Colors.white24;
  static const Color grey = Colors.grey;

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        background: darkBackground,
        surface: darkSurface,
        border: darkBorder,
        text: darkText,
        secondary: darkSecondary,
        primary: darkAccent,
        onPrimary: darkOnAccent,
      );

  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        background: lightBackground,
        surface: lightSurface,
        border: lightBorder,
        text: lightText,
        secondary: lightSecondary,
        primary: accent,
        onPrimary: onAccent,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color border,
    required Color text,
    required Color secondary,
    required Color primary,
    required Color onPrimary,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: primary,
      onSecondary: onPrimary,
      surface: surface,
      onSurface: text,
      outline: border,
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: scheme,
      fontFamily: 'Comfortaa',
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      dividerColor: border,
      textTheme: ThemeData(brightness: brightness).textTheme.apply(
            bodyColor: text,
            displayColor: text,
            fontFamily: 'Comfortaa',
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: secondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface,
        contentTextStyle: TextStyle(color: text),
      ),
    );
  }
}
