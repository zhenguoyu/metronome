import 'package:flutter/material.dart';
import 'package:metronome/ui/screens/metronome_screen.dart';

class MetronomeApp extends StatelessWidget {
  const MetronomeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '古筝节拍器',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const MetronomeScreen(),
    );
  }

  ThemeData _buildTheme() {
    const seedColor = Color(0xFFE94560);
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: seedColor,
      brightness: Brightness.dark,
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
    );
  }
}
