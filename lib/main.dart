import 'package:flutter/material.dart';
import 'screens/planner_screen.dart';

void main() {
  runApp(const DailyTrackerApp());
}

class DailyTrackerApp extends StatelessWidget {
  const DailyTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Наш ежедневник',
      debugShowCheckedModeBanner: false,

      // Общая цветовая схема приложения.
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF101116),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B8CFF),
          brightness: Brightness.dark,
        ).copyWith(
          surface: const Color(0xFF191A22),
          primary: const Color(0xFFB8ACFF),
          onPrimary: const Color(0xFF181622),
        ),
      ),

      // Экран, который открывается при запуске.
      home: const PlannerScreen(),
    );
  }
}