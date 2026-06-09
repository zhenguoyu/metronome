import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/metronome_config.dart';
import 'package:metronome/models/time_signature.dart';

void main() {
  group('MetronomeConfig', () {
    test('default config uses 4/4 at 120 BPM with masterVolume 1.5', () {
      final config = MetronomeConfig();
      expect(config.signature, TimeSignature.common44);
      expect(config.bpm, 120);
      expect(config.masterVolume, 1.5);
      expect(config.flashEnabled, false);
      expect(config.vibrateEnabled, false);
    });

    test('volumeFor = fixed ratio × masterVolume', () {
      final config = MetronomeConfig(masterVolume: 2.0);
      expect(config.volumeFor(BeatAccent.strong), 2.0);      // 1.0 × 2.0
      expect(config.volumeFor(BeatAccent.weak), 1.2);        // 0.6 × 2.0
      expect(config.volumeFor(BeatAccent.subStrong), 1.6);   // 0.8 × 2.0
      expect(config.volumeFor(BeatAccent.silent), 0.0);
    });

    test('volumeFor with default masterVolume 1.5', () {
      final config = MetronomeConfig();
      expect(config.volumeFor(BeatAccent.strong), 1.5);
    });

    test('copyWith creates modified copy', () {
      final original = MetronomeConfig(bpm: 120);
      final modified = original.copyWith(bpm: 80, masterVolume: 2.5);
      expect(modified.bpm, 80);
      expect(modified.masterVolume, 2.5);
      expect(original.bpm, 120);
      expect(original.masterVolume, 1.5);
    });
  });
}
