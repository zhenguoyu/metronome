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

    test('setMasterVolume clamps below-zero to 0.0', () {
      notifier.setMasterVolume(-0.5);
      expect(notifier.state.config.masterVolume, 0.0);
    });

    test('setMasterVolume clamps above-max to 3.0', () {
      notifier.setMasterVolume(5.0);
      expect(notifier.state.config.masterVolume, 3.0);
    });

    test('setMasterVolume accepts valid value within range', () {
      notifier.setMasterVolume(2.0);
      expect(notifier.state.config.masterVolume, 2.0);
    });
  });
}
