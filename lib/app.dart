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
    // 宣纸素雅 — 暖米白色系
    final base = ThemeData.light(useMaterial3: true);
    final scheme = base.colorScheme.copyWith(
      primary: const Color(0xFFB8936E),       // 古铜金（略深，适应浅底）
      onPrimary: const Color(0xFFFFFFFF),
      secondary: const Color(0xFFC9A87C),
      onSecondary: const Color(0xFFFFFFFF),
      surface: const Color(0xFFFAF7F2),       // 宣纸暖白 — 主背景
      onSurface: const Color(0xFF2C2824),     // 深棕 — 主文字
      surfaceVariant: const Color(0xFFF0ECE4),// 略深米色 — 卡片
      onSurfaceVariant: const Color(0xFF8B8478),
      outline: const Color(0xFFD4CEC4),       // 浅暖灰 — 边框
      outlineVariant: const Color(0xFFE8E3DA),
      error: const Color(0xFFD9856B),
      onError: const Color(0xFFFFFFFF),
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
