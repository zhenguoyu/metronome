import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/time_signature.dart';

void main() {
  group('TimeSignature', () {
    test('common44 has correct accents: strong-weak-subStrong-weak', () {
      final ts = TimeSignature.common44;
      expect(ts.numerator, 4);
      expect(ts.denominator, 4);
      expect(ts.accents, [
        BeatAccent.strong,
        BeatAccent.weak,
        BeatAccent.subStrong,
        BeatAccent.weak,
      ]);
    });

    test('common24 has correct accents: strong-weak', () {
      final ts = TimeSignature.common24;
      expect(ts.numerator, 2);
      expect(ts.accents, [BeatAccent.strong, BeatAccent.weak]);
    });

    test('common34 has correct accents: strong-weak-weak', () {
      final ts = TimeSignature.common34;
      expect(ts.numerator, 3);
      expect(ts.accents, [BeatAccent.strong, BeatAccent.weak, BeatAccent.weak]);
    });

    test('common68 has correct accents: strong-weak-weak-subStrong-weak-weak', () {
      final ts = TimeSignature.common68;
      expect(ts.numerator, 6);
      expect(ts.accents, [
        BeatAccent.strong,
        BeatAccent.weak,
        BeatAccent.weak,
        BeatAccent.subStrong,
        BeatAccent.weak,
        BeatAccent.weak,
      ]);
    });

    test('presets contains all common time signatures', () {
      expect(TimeSignature.presets.length, 4);
      expect(TimeSignature.presets.contains(TimeSignature.common24), true);
      expect(TimeSignature.presets.contains(TimeSignature.common44), true);
    });

    test('displayName returns correct format', () {
      expect(TimeSignature.common44.displayName, '4/4');
      expect(TimeSignature.common24.displayName, '2/4');
    });

    test('chineseName returns correct description', () {
      expect(TimeSignature.common44.chineseName, '一板三眼');
      expect(TimeSignature.common24.chineseName, '一板一眼');
    });

    test('equals operator works correctly', () {
      final a = TimeSignature.common44;
      final b = TimeSignature.common44;
      expect(a, equals(b));
      expect(a, isNot(equals(TimeSignature.common24)));
    });
  });
}
