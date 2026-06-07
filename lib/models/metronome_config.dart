import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/time_signature.dart';

/// 节拍器配置（用户设定，不随播放变化）
class MetronomeConfig {
  final TimeSignature signature;
  final int bpm;
  final double strongVolume;
  final double weakVolume;
  final double subStrongVolume;
  final bool flashEnabled;
  final bool vibrateEnabled;

  const MetronomeConfig({
    this.signature = TimeSignature.common44,
    this.bpm = 120,
    this.strongVolume = 1.0,
    this.weakVolume = 0.6,
    this.subStrongVolume = 0.8,
    this.flashEnabled = false,
    this.vibrateEnabled = false,
  });

  /// 获取指定强弱属性的音量
  double volumeFor(BeatAccent accent) {
    return switch (accent) {
      BeatAccent.strong => strongVolume,
      BeatAccent.weak => weakVolume,
      BeatAccent.subStrong => subStrongVolume,
      BeatAccent.silent => 0.0,
    };
  }

  MetronomeConfig copyWith({
    TimeSignature? signature,
    int? bpm,
    double? strongVolume,
    double? weakVolume,
    double? subStrongVolume,
    bool? flashEnabled,
    bool? vibrateEnabled,
  }) {
    return MetronomeConfig(
      signature: signature ?? this.signature,
      bpm: bpm ?? this.bpm,
      strongVolume: strongVolume ?? this.strongVolume,
      weakVolume: weakVolume ?? this.weakVolume,
      subStrongVolume: subStrongVolume ?? this.subStrongVolume,
      flashEnabled: flashEnabled ?? this.flashEnabled,
      vibrateEnabled: vibrateEnabled ?? this.vibrateEnabled,
    );
  }
}
