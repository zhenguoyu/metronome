import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/app.dart';
import 'package:metronome/engine/audio_engine.dart';
import 'package:metronome/state/metronome_notifier.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // 创建 AudioEngine 并等待初始化完成
  final audioEngine = AudioEngine();
  await audioEngine.init();

  runApp(
    ProviderScope(
      overrides: [
        // 将已初始化的 AudioEngine 注入 Provider
        audioEngineProvider.overrideWithValue(audioEngine),
      ],
      child: const MetronomeApp(),
    ),
  );
}
