import 'package:flutter/foundation.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/metronome_config.dart';

/// 节拍器当前状态的不可变快照
@immutable
class MetronomeState {
  final MetronomeConfig config;
  final EngineStatus status;
  final int currentBeat;

  const MetronomeState({
    required this.config,
    this.status = EngineStatus.idle,
    this.currentBeat = 0,
  });

  MetronomeState copyWith({
    MetronomeConfig? config,
    EngineStatus? status,
    int? currentBeat,
  }) {
    return MetronomeState(
      config: config ?? this.config,
      status: status ?? this.status,
      currentBeat: currentBeat ?? this.currentBeat,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MetronomeState &&
          config == other.config &&
          status == other.status &&
          currentBeat == other.currentBeat;

  @override
  int get hashCode => Object.hash(config, status, currentBeat);
}
