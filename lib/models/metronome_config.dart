import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/time_signature.dart';

/// 节拍器配置（用户设定，不随播放变化）
class MetronomeConfig {
  final TimeSignature signature;
  final int bpm;
  final bool flashEnabled;
  final bool vibrateEnabled;

  const MetronomeConfig({
    this.signature = TimeSignature.common44,
    this.bpm = 120,
    this.flashEnabled = false,
    this.vibrateEnabled = false,
  });

  /// 获取指定强弱属性的播放音量
  ///
  /// 所有非静默拍统一用满音量（1.0），强弱区别由 WAV 文件本身的频率/包络体现。
  /// 这样能让节拍器在嘈杂环境下尽可能响亮。
  double volumeFor(BeatAccent accent) {
    return accent == BeatAccent.silent ? 0.0 : 1.0;
  }

  MetronomeConfig copyWith({
    TimeSignature? signature,
    int? bpm,
    bool? flashEnabled,
    bool? vibrateEnabled,
  }) {
    return MetronomeConfig(
      signature: signature ?? this.signature,
      bpm: bpm ?? this.bpm,
      flashEnabled: flashEnabled ?? this.flashEnabled,
      vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
    );
  }
}
