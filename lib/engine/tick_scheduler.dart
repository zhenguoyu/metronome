import 'dart:async';

/// 高精度定时器调度抽象接口（可注入 Mock 用于测试）
abstract class TickScheduler {
  /// 启动周期调度，每次回调在 [interval] 后触发
  void start(Duration interval, void Function() callback);

  /// 停止调度
  void stop();

  /// 运行时修改间隔（不停止/重启调度器）
  void updateInterval(Duration interval);
}

/// 定时精度回调：实际间隔(ms)、漂移偏差(ms)
typedef TickTimingCallback = void Function(double actualIntervalMs, double driftMs);

/// 基于 Dart Timer 的定时器实现，带时间戳漂移补偿
///
/// 核心策略：Timer 仅作为"唤醒信号"，实际基于
/// 启动时记录的时间戳计算期望触发时间。
class RealTickScheduler implements TickScheduler {
  Timer? _timer;
  int _beatIndex = 0;
  DateTime? _startTime;
  DateTime? _lastTickTime;
  Duration _interval = Duration.zero;
  void Function()? _callback;
  TickTimingCallback? onTiming;

  @override
  void start(Duration interval, void Function() callback) {
    stop();
    _interval = interval;
    _callback = callback;
    _beatIndex = 0;
    _startTime = DateTime.now();
    _lastTickTime = _startTime;
    _scheduleNext();
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    _callback = null;
    _lastTickTime = null;
  }

  @override
  void updateInterval(Duration interval) {
    _interval = interval;
  }

  void _scheduleNext() {
    _timer?.cancel();
    final now = DateTime.now();
    final expectedTime = _startTime!.add(_interval * _beatIndex);
    final delay = expectedTime.difference(now);
    final actualDelay = delay.isNegative ? Duration.zero : delay;
    _timer = Timer(actualDelay, _tick);
  }

  void _tick() {
    if (_callback == null) return;
    final tickTime = DateTime.now();
    // 计算实际间隔和漂移偏差
    if (_lastTickTime != null) {
      final actualIntervalMs =
          tickTime.difference(_lastTickTime!).inMicroseconds / 1000.0;
      final expectedMs = _interval.inMilliseconds.toDouble();
      final driftMs = actualIntervalMs - expectedMs;
      onTiming?.call(actualIntervalMs, driftMs);
    }
    _lastTickTime = tickTime;
    _callback!();
    _beatIndex++;
    _scheduleNext();
  }
}
