import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/time_signature.dart';

/// 节拍器配置（用户设定，不随播放变化）
class MetronomeConfig {
  final TimeSignature signature;
  final int bpm;
  /// 全局音量乘数，范围 0.0–3.0（1.0=100%，1.5=150%，3.0=300%）
  final double masterVolume;
  final bool flashEnabled;
  final bool vibrateEnabled;

  const MetronomeConfig({
    this.signature = TimeSignature.common44,
    this.bpm = 120,
    this.masterVolume = 1.5,
    this.flashEnabled = false,
    this.vibrateEnabled = false,
  });

  /// 获取指定强弱属性的最终音量（固定比例 × masterVolume）
  double volumeFor(BeatAccent accent) {
    final ratio = switch (accent) {
      BeatAccent.strong    => 1.0,
      BeatAccent.weak      => 0.6,
      BeatAccent.subStrong => 0.8,
      BeatAccent.silent    => 0.0,
    };
    return ratio * masterVolume;
  }

  MetronomeConfig copyWith({
    TimeSignature? signature,
    int? bpm,
    double? masterVolume,
    bool? flashEnabled,
    bool? vibrateEnabled,
  }) {
    return MetronomeConfig(
      signature: signature ?? this.signature,
      bpm: bpm ?? this.bpm,
      masterVolume: masterVolume ?? this.masterVolume,
      flashEnabled: flashEnabled ?? this.flashEnabled,
      vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
    );
  }
}
