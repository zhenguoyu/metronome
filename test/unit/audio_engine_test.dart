import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/engine/audio_engine.dart';

void main() {
  group('AudioEngine', () {
    test('starts uninitialized', () {
      final engine = AudioEngine();
      expect(engine.isInitialized, false);
    });

    test('dispose is safe when not initialized', () {
      final engine = AudioEngine();
      expect(() => engine.dispose(), returnsNormally);
    });

    test('playTick is safe when not initialized', () {
      final engine = AudioEngine();
      expect(
        () => engine.playTick(BeatAccent.strong),
        returnsNormally,
      );
    });

    test('playTick is safe for all accent types', () {
      final engine = AudioEngine();
      expect(
        () {
          engine.playTick(BeatAccent.strong);
          engine.playTick(BeatAccent.weak);
          engine.playTick(BeatAccent.subStrong);
          engine.playTick(BeatAccent.silent);
        },
        returnsNormally,
      );
    });
  });
}
