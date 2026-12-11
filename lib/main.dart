import 'package:flutter/material.dart';
import 'screens/auth_gate.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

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
      home: const AuthGate(),
    );
  }
}