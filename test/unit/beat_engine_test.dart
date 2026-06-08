import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/engine/beat_engine.dart';
import 'package:metronome/engine/tick_scheduler.dart';

class MockTickScheduler extends Mock implements TickScheduler {}

void main() {
  late MockTickScheduler mockScheduler;
  late BeatEngine engine;

  setUpAll(() {
    registerFallbackValue(Duration.zero);
    registerFallbackValue(() {});
  });

  setUp(() {
    mockScheduler = MockTickScheduler();
    engine = BeatEngine(
      scheduler: mockScheduler,
      signature: TimeSignature.common44,
      bpm: 120,
    );
  });

  group('BeatEngine - start/pause/stop', () {
    test('initial state is idle', () {
      expect(engine.status, EngineStatus.idle);
      expect(engine.currentBeat, 0);
    });

    test('start changes status to running and schedules timer', () {
      engine.start();
      expect(engine.status, EngineStatus.running);
      verify(() => mockScheduler.start(
            any(),
            any(),
          )).called(1);
    });

    test('pause changes status to paused and stops scheduler', () {
      engine.start();
      engine.pause();
      expect(engine.status, EngineStatus.paused);
      verify(() => mockScheduler.stop()).called(1);
    });

    test('resume restarts scheduler', () {
      engine.start();
      engine.pause();
      engine.resume();
      expect(engine.status, EngineStatus.running);
      // start called twice (initial + resume)
      verify(() => mockScheduler.start(any(), any())).called(2);
    });

    test('stop resets status to idle and beat to 0', () {
      engine.start();
      engine.stop();
      expect(engine.status, EngineStatus.idle);
      expect(engine.currentBeat, 0);
      verify(() => mockScheduler.stop()).called(1);
    });

    test('pause when idle does nothing', () {
      engine.pause();
      verifyNever(() => mockScheduler.stop());
    });
  });

  group('BeatEngine - tick behavior', () {
    test('tick advances currentBeat and calls onTick with correct accent', () {
      late int tickBeat;
      late BeatAccent tickAccent;
      engine.onTick = (beat, accent) {
        tickBeat = beat;
        tickAccent = accent;
      };
      engine.start();
      // Capture the callback
      final captured = verify(() => mockScheduler.start(any(), captureAny()));
      final callback = captured.captured.first as void Function();

      // Simulate first tick
      callback();
      expect(tickBeat, 0);
      expect(tickAccent, BeatAccent.strong);
      expect(engine.currentBeat, 1);

      // Simulate second tick
      callback();
      expect(tickBeat, 1);
      expect(tickAccent, BeatAccent.weak);
      expect(engine.currentBeat, 2);
    });

    test('tick wraps around after numerator beats', () {
      late List<BeatAccent> accents = [];
      engine.onTick = (_, accent) => accents.add(accent);
      engine.start();
      final captured = verify(() => mockScheduler.start(any(), captureAny()));
      final callback = captured.captured.first as void Function();

      // 4 beats for 4/4
      for (int i = 0; i < 6; i++) {
        callback();
      }
      // After 4 beats, wraps: [strong, weak, subStrong, weak, strong, weak]
      expect(accents[0], BeatAccent.strong);
      expect(accents[4], BeatAccent.strong); // wrapped
      expect(accents[5], BeatAccent.weak);
    });
  });

  group('BeatEngine - BPM and signature', () {
    test('updateBpm changes internal bpm and scheduler interval', () {
      engine.updateBpm(80);
      expect(engine.bpm, 80);
      // 80 BPM = 750ms interval
      final expectedInterval = Duration(milliseconds: (60000 / 80).round());
      verify(() => mockScheduler.updateInterval(expectedInterval)).called(1);
    });

    test('setSignature updates signature when idle', () {
      engine.setSignature(TimeSignature.common24);
      expect(engine.signature, TimeSignature.common24);
    });

    test('setSignature updates signature when paused', () {
      engine.start();
      engine.pause();
      engine.setSignature(TimeSignature.common24);
      expect(engine.signature, TimeSignature.common24);
    });

    test('setSignature does nothing when running', () {
      engine.start();
      engine.setSignature(TimeSignature.common24);
      expect(engine.signature, TimeSignature.common44); // unchanged
    });
  });
}
