import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/metronome_config.dart';
import 'package:metronome/models/time_signature.dart';

void main() {
  group('MetronomeConfig', () {
    test('default config uses 4/4 at 120 BPM', () {
      final config = MetronomeConfig();
      expect(config.signature, TimeSignature.common44);
      expect(config.bpm, 120);
      expect(config.flashEnabled, false);
      expect(config.vibrateEnabled, false);
    });

    test('volumeFor returns correct volume per accent', () {
      final config = MetronomeConfig(
        strongVolume: 1.0,
        weakVolume: 0.5,
        subStrongVolume: 0.75,
      );
      expect(config.volumeFor(BeatAccent.strong), 1.0);
      expect(config.volumeFor(BeatAccent.weak), 0.5);
      expect(config.volumeFor(BeatAccent.subStrong), 0.75);
      expect(config.volumeFor(BeatAccent.silent), 0.0);
    });

    test('copyWith creates modified copy', () {
      final original = MetronomeConfig(bpm: 120);
      final modified = original.copyWith(bpm: 80);
      expect(modified.bpm, 80);
      expect(original.bpm, 120); // original unchanged
      expect(modified.signature, original.signature); // other fields preserve
    });
  });
}
