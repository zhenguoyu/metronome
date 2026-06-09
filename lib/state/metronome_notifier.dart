import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/engine/audio_engine.dart';
import 'package:metronome/engine/beat_engine.dart';
import 'package:metronome/engine/tick_scheduler.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/metronome_config.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/state/metronome_state.dart';

final audioEngineProvider = Provider<AudioEngine>((ref) {
  final engine = AudioEngine();
  ref.onDispose(() => engine.dispose());
  return engine;
});

final beatEngineProvider = Provider<BeatEngine>((ref) {
  return BeatEngine(scheduler: RealTickScheduler());
});

final metronomeProvider =
    StateNotifierProvider<MetronomeNotifier, MetronomeState>((ref) {
  final beatEngine = ref.watch(beatEngineProvider);
  final audioEngine = ref.watch(audioEngineProvider);
  return MetronomeNotifier(beatEngine, audioEngine);
});

/// 节拍器状态管理 — 核心逻辑中枢
///
/// 协调 BeatEngine 和 AudioEngine，将底层事件转化为 UI 可消费的不可变状态
class MetronomeNotifier extends StateNotifier<MetronomeState> {
  final BeatEngine _beatEngine;
  final AudioEngine _audioEngine;

  MetronomeNotifier(this._beatEngine, this._audioEngine)
      : super(MetronomeState(config: MetronomeConfig())) {
    _beatEngine.onTick = _onTick;
    _beatEngine.onDriftReport = (actualMs, driftMs) {
      state = state.copyWith(driftMs: driftMs);
    };
  }

  void _onTick(int beatIndex, BeatAccent accent) {
    final volume = state.config.volumeFor(accent);
    _audioEngine.playTick(accent, volume: volume);
    state = state.copyWith(currentBeat: beatIndex);
  }

  /// 启动节拍
  void start() {
    if (state.status == EngineStatus.running) return;
    if (state.status == EngineStatus.paused) {
      _beatEngine.resume();
      state = state.copyWith(status: EngineStatus.running);
      return;
    }
    _beatEngine.start();
    state = state.copyWith(status: EngineStatus.running, currentBeat: 0);
  }

  /// 暂停
  void pause() {
    if (state.status != EngineStatus.running) return;
    _beatEngine.pause();
    state = state.copyWith(status: EngineStatus.paused);
  }

  /// 停止
  void stop() {
    _beatEngine.stop();
    state = state.copyWith(status: EngineStatus.idle, currentBeat: 0);
  }

  /// 切换播放/暂停
  void toggle() {
    if (state.status == EngineStatus.running) {
      pause();
    } else {
      start();
    }
  }

  /// 设置速度
  void setBpm(int bpm) {
    final clamped = bpm.clamp(20, 300);
    _beatEngine.updateBpm(clamped);
    state = state.copyWith(config: state.config.copyWith(bpm: clamped));
  }

  /// 切换拍号（引擎 running 时不允许，state 从引擎同步实际值）
  void setSignature(TimeSignature signature) {
    _beatEngine.setSignature(signature);
    // 从引擎读取实际拍号（引擎在 running 时会忽略切换，保持旧值）
    state = state.copyWith(
      config: state.config.copyWith(signature: _beatEngine.signature),
      currentBeat: 0,
    );
  }

  /// 启用/禁用闪光灯
  void setFlash(bool enabled) {
    state = state.copyWith(config: state.config.copyWith(flashEnabled: enabled));
  }

  /// 启用/禁用震动
  void setVibrate(bool enabled) {
    state = state.copyWith(config: state.config.copyWith(vibrateEnabled: enabled));
  }

  /// 设置全局音量乘数（0.0–3.0）
  void setMasterVolume(double v) {
    state = state.copyWith(
      config: state.config.copyWith(masterVolume: v.clamp(0.0, 3.0)),
    );
  }
}
