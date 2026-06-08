import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:soundpool/soundpool.dart';
import 'package:metronome/models/beat_accent.dart';

/// 音频引擎 — 封装 Soundpool 的音色播放
///
/// 音量差异已内置于 WAV 文件振幅中：
///   strong=100%, subStrong=75%, weak=55%
/// 播放时不再单独设置音量（25ms 短音来不及异步调整）
class AudioEngine {
  Soundpool? _pool;
  bool _initialized = false;

  final Map<BeatAccent, int> _soundIds = {};

  bool get isInitialized => _initialized;

  /// 初始化引擎：创建 Soundpool 实例并预加载所有音色
  Future<void> init() async {
    if (_initialized) return;
    _pool = Soundpool.fromOptions(options: SoundpoolOptions());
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
  /// 强拍双发：2ms 后再次触发，叠加增强音量
  void playTick(BeatAccent accent) {
    if (!_initialized || _pool == null) return;
    final soundId = _soundIds[accent];
    if (soundId == null) return;
    _pool!.play(soundId);
    // 强拍第二次触发（2ms 延迟 = 双音叠加）
    if (accent == BeatAccent.strong) {
      Future.delayed(const Duration(milliseconds: 2), () {
        if (_initialized && _pool != null) {
          _pool!.play(soundId);
        }
      });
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
