import 'package:flutter/material.dart';
import 'package:metronome/ui/screens/metronome_screen.dart';

class MetronomeApp extends StatelessWidget {
  const MetronomeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '七七的节拍器',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const MetronomeScreen(),
    );
  }

  ThemeData _buildTheme() {
    // 从 dark scheme 派生，用 copyWith 覆盖关键颜色
    final base = ThemeData.dark(useMaterial3: true);
    final scheme = base.colorScheme.copyWith(
      primary: const Color(0xFFC9A87C),
      onPrimary: const Color(0xFF1C1B1A),
      secondary: const Color(0xFFB89B72),
      onSecondary: const Color(0xFF1C1B1A),
      surface: const Color(0xFF1C1B1A),
      onSurface: const Color(0xFFE8E0D5),
      surfaceVariant: const Color(0xFF2E2B28),
      onSurfaceVariant: const Color(0xFF9B958A),
      outline: const Color(0xFF3A3632),
      outlineVariant: const Color(0xFF252423),
      error: const Color(0xFFD9856B),
      onError: const Color(0xFF1C1B1A),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 72,
          fontWeight: FontWeight.w200,
          letterSpacing: -2,
        ),
        headlineSmall: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w400,
          letterSpacing: 1.2,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.5,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
          letterSpacing: 1.5,
        ),
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          letterSpacing: 3,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: scheme.surfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceVariant,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline, thickness: 0.5),
    );
  }
}
