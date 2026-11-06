import 'package:flutter/material.dart';

import 'landing_page.dart';

void main() {
  /// Purple-themed e-commerce landing page matching the NEXORA mockup.
  runApp(const NexoraApp());
}

class NexoraApp extends StatelessWidget {
  const NexoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEXORA',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFDDE8F8),
        fontFamily: 'Poppins',
        textTheme: const TextTheme(
          bodyLarge: TextStyle(
            color: Color(0xFF0B1935),
            fontSize: 15,
            height: 1.45,
          ),
          bodyMedium: TextStyle(
            color: Color(0xFF0B1935),
            fontSize: 13,
            height: 1.4,
          ),
        ),
      ),
      home: const NexoraLandingPage(),
    );
  }
}
