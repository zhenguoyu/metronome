import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/engine/tick_scheduler.dart' show TickScheduler, RealTickScheduler;

/// 节拍引擎回调：当前拍索引、该拍的强弱属性
typedef TickCallback = void Function(int beatIndex, BeatAccent accent);

/// 精度回调：实际间隔(ms)、漂移偏差(ms)
typedef DriftCallback = void Function(double actualIntervalMs, double driftMs);

/// 节拍引擎 — 高精度节拍时序调度核心
///
/// 职责：
/// 1. 驱动 TickScheduler 按 BPM 间隔触发
/// 2. 维护拍位计算（0 ~ numerator-1 循环）
/// 3. 状态管理（idle / running / paused）
/// 4. BPM 热更新（不中断播放）
/// 5. 拍号切换（仅 idle 状态允许）
class BeatEngine {
  final TickScheduler _scheduler;
  TimeSignature _signature;
  int _bpm;
  EngineStatus _status = EngineStatus.idle;
  int _currentBeat = 0;

  BeatEngine({
    required TickScheduler scheduler,
    TimeSignature signature = TimeSignature.common44,
    int bpm = 120,
  })  : _scheduler = scheduler,
        _signature = signature,
        _bpm = bpm;

  EngineStatus get status => _status;
  int get currentBeat => _currentBeat;
  int get bpm => _bpm;
  TimeSignature get signature => _signature;

  TickCallback? onTick;
  DriftCallback? onDriftReport;

  /// 启动节拍
  void start() {
    _currentBeat = 0;
    _status = EngineStatus.running;
    _scheduleNext();
    // 只在 RealTickScheduler 上绑定定时回调
    if (_scheduler is RealTickScheduler) {
      (_scheduler as RealTickScheduler).onTiming =
          (actualMs, driftMs) => onDriftReport?.call(actualMs, driftMs);
    }
  }

  /// 暂停（保留位置）
  void pause() {
    if (_status != EngineStatus.running) return;
    _status = EngineStatus.paused;
    _scheduler.stop();
    // 注意：暂停不重置 currentBeat
  }

  /// 恢复暂停
  void resume() {
    if (_status != EngineStatus.paused) return;
    _status = EngineStatus.running;
    // 恢复时从当前 beat 继续
    _scheduleNext();
  }

  /// 停止（重置位置）
  void stop() {
    _status = EngineStatus.idle;
    _currentBeat = 0;
    _scheduler.stop();
  }

  /// 运行时修改 BPM（不中断播放）
  void updateBpm(int newBpm) {
    _bpm = newBpm;
    _scheduler.updateInterval(_beatInterval);
  }

  /// 切换拍号（仅 idle/paused 状态允许，running 时不允许）
  void setSignature(TimeSignature signature) {
    if (_status == EngineStatus.running) return;
    _signature = signature;
    _currentBeat = 0;
  }

  Duration get _beatInterval => Duration(milliseconds: (60000 / _bpm).round());

  void _scheduleNext() {
    _scheduler.start(_beatInterval, _onTick);
  }

  void _onTick() {
    if (_status != EngineStatus.running) return;
    final accent = _signature.accents[_currentBeat];
    onTick?.call(_currentBeat, accent);
    _currentBeat = (_currentBeat + 1) % _signature.numerator;
  }
}
