import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:soundpool/soundpool.dart';
import 'package:metronome/models/beat_accent.dart';

/// 音频引擎 — 封装 Soundpool 的音色播放
///
/// 职责：
/// - 预加载强拍/弱拍/次强拍 WAV 到内存
/// - 根据 BeatAccent 触发对应音色
/// - 音量分级管理
class AudioEngine {
  Soundpool? _pool;
  bool _initialized = false;

  final Map<BeatAccent, int> _soundIds = {};

  bool get isInitialized => _initialized;

  /// 初始化引擎：创建 Soundpool 实例并预加载所有音色
  Future<void> init() async {
    if (_initialized) return;
    _pool = Soundpool.fromOptions(
      options: SoundpoolOptions(streamType: StreamType.music, maxStreams: 8),
    );
    try {
      _soundIds[BeatAccent.strong] = await _pool!.load(
        await rootBundle.load('assets/sounds/strong_tick.wav'),
      );
      _soundIds[BeatAccent.weak] = await _pool!.load(
        await rootBundle.load('assets/sounds/weak_tick.wav'),
      );
      _soundIds[BeatAccent.subStrong] = await _pool!.load(
        await rootBundle.load('assets/sounds/sub_strong_tick.wav'),
      );
      _initialized = true;
    } catch (e) {
      _initialized = false;
      debugPrint('AudioEngine: failed to load sounds: $e');
    }
  }

  /// 播放一次拍点音（非阻塞）
  void playTick(BeatAccent accent, {double volume = 1.0}) {
    if (!_initialized || _pool == null) return;
    final soundId = _soundIds[accent];
    if (soundId != null) {
      // 同时叠加两路相同音源。Android SoundPool 单路音量上限是 1.0，
      // 叠加多路能在混音阶段提高感知响度，适合节拍器这种极短声音。
      for (var i = 0; i < 2; i++) {
        _pool!.play(soundId).then((streamId) {
          if (streamId > 0) {
            _pool!.setVolume(streamId: streamId, volume: volume);
          }
        });
      }
    }
  }

  /// 释放所有资源
  void dispose() {
    _pool?.release();
    _pool = null;
    _initialized = false;
    _soundIds.clear();
  }
}
