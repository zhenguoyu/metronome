import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/app.dart';
import 'package:metronome/engine/audio_engine.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Pre-init audio engine
  final audioEngine = AudioEngine();
  audioEngine.init();

  runApp(
    const ProviderScope(
      child: MetronomeApp(),
    ),
  );
}
