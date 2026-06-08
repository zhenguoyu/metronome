import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:metronome/engine/audio_engine.dart';
import 'package:metronome/engine/beat_engine.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/state/metronome_notifier.dart';

class MockBeatEngine extends Mock implements BeatEngine {}
class MockAudioEngine extends Mock implements AudioEngine {}

void main() {
  late MockBeatEngine mockBeat;
  late MockAudioEngine mockAudio;
  late MetronomeNotifier notifier;

  setUp(() {
    mockBeat = MockBeatEngine();
    mockAudio = MockAudioEngine();
    when(() => mockBeat.status).thenReturn(EngineStatus.idle);
    notifier = MetronomeNotifier(mockBeat, mockAudio);
  });

  group('MetronomeNotifier - start/pause/stop', () {
    test('initial state is idle', () {
      expect(notifier.state.status, EngineStatus.idle);
      expect(notifier.state.currentBeat, 0);
    });

    test('start changes to running and starts beat engine', () {
      notifier.start();
      verify(() => mockBeat.start()).called(1);
      expect(notifier.state.status, EngineStatus.running);
    });

    test('pause changes to paused', () {
      notifier.start();
      reset(mockBeat);
      when(() => mockBeat.status).thenReturn(EngineStatus.running);
      notifier.pause();
      verify(() => mockBeat.pause()).called(1);
      expect(notifier.state.status, EngineStatus.paused);
    });

    test('stop resets to idle', () {
      notifier.start();
      notifier.stop();
      verify(() => mockBeat.stop()).called(1);
      expect(notifier.state.status, EngineStatus.idle);
      expect(notifier.state.currentBeat, 0);
    });

    test('toggle switches between play and pause', () {
      notifier.toggle();
      expect(notifier.state.status, EngineStatus.running);
      notifier.toggle();
      verify(() => mockBeat.pause()).called(1);
    });
  });

  group('MetronomeNotifier - config changes', () {
    test('setBpm clamps to 20-300 and updates engine', () {
      notifier.setBpm(500);
      verify(() => mockBeat.updateBpm(300)).called(1);
      expect(notifier.state.config.bpm, 300);

      notifier.setBpm(10);
      verify(() => mockBeat.updateBpm(20)).called(1);
      expect(notifier.state.config.bpm, 20);
    });

    test('setSignature updates signature', () {
      when(() => mockBeat.signature).thenReturn(TimeSignature.common24);
      notifier.setSignature(TimeSignature.common24);
      verify(() => mockBeat.setSignature(TimeSignature.common24)).called(1);
      expect(notifier.state.config.signature, TimeSignature.common24);
    });
  });
}
