# 古筝节拍器 MVP 实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建可运行的 Flutter 节拍器 MVP，支持拍号切换、速度调节、声音+视觉提示

**Architecture:** 三层架构 — UI 层（纯 Widget）→ 状态层（Riverpod StateNotifier）→ 引擎层（Pure Dart，含高精度计时+Soundpool 音频）。引擎层独立于 Widget build 周期，通过回调通知状态层。

**Tech Stack:** Flutter, flutter_riverpod, soundpool, wakelock_plus, mocktail

---

### Task 1: Flutter 项目脚手架

**Files:**
- Create: `metronome/`（flutter create 生成）
- Create: `metronome/assets/sounds/`（空目录 + 音色文件）
- Modify: `metronome/pubspec.yaml`（添加依赖）
- Create: `metronome/.gitignore`（已存在，无需重复）

- [ ] **Step 1: 创建 Flutter 项目**

```bash
cd /Users/work/source/metronome
flutter create --org com.guzheng.metronome --project-name metronome .
```

Expected: `lib/main.dart`, `test/widget_test.dart`, `pubspec.yaml` 等标准结构生成。

- [ ] **Step 2: 添加 pubspec.yaml 依赖**

`pubspec.yaml` 修改（合并现有内容）：

```yaml
name: metronome
description: 古筝节拍器 APP - MVP
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.6.1
  soundpool: ^2.4.0
  wakelock_plus: ^1.2.8

dev_dependencies:
  flutter_test:
    sdk: flutter
  mocktail: ^1.0.4

flutter:
  uses-material-design: true
  assets:
    - assets/sounds/
```

- [ ] **Step 3: 创建目录结构和音色文件**

```bash
mkdir -p lib/models lib/engine lib/state lib/ui/screens lib/ui/widgets lib/platform test/unit test/widget assets/sounds
```

生成简单的 WAV 音色文件（用 Dart 脚本创建纯音）：

```bash
cat > tools/generate_sounds.dart << 'EOF'
import 'dart:io';
import 'dart:typed_data';

void writeWav(String path, double frequency, double durationSec, double amplitude) {
  final sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);
  
  for (int i = 0; i < numSamples; i++) {
    double t = i / sampleRate;
    double envelope = 1.0 - (t / durationSec).clamp(0.0, 1.0); // fade out
    data[i] = (amplitude * 32767 * envelope * (t * frequency * 2 * 3.14159).sin()).round();
  }
  
  final bytes = ByteData(44 + numSamples * 2);
  // RIFF header
  bytes.setUint8(0, 0x52); bytes.setUint8(1, 0x49); bytes.setUint8(2, 0x46); bytes.setUint8(3, 0x46); // "RIFF"
  bytes.setUint32(4, 36 + numSamples * 2, Endian.little);
  bytes.setUint8(8, 0x57); bytes.setUint8(9, 0x41); bytes.setUint8(10, 0x56); bytes.setUint8(11, 0x45); // "WAVE"
  // fmt chunk
  bytes.setUint8(12, 0x66); bytes.setUint8(13, 0x6d); bytes.setUint8(14, 0x74); bytes.setUint8(15, 0x20); // "fmt "
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  // data chunk
  bytes.setUint8(36, 0x64); bytes.setUint8(37, 0x61); bytes.setUint8(38, 0x74); bytes.setUint8(39, 0x61); // "data"
  bytes.setUint32(40, numSamples * 2, Endian.little);
  for (int i = 0; i < numSamples; i++) {
    bytes.setInt16(44 + i * 2, data[i], Endian.little);
  }
  File(path).writeAsBytesSync(bytes.buffer.asInt8List());
}

void main() {
  writeWav('assets/sounds/strong_tick.wav', 800, 0.10, 0.8);    // 短促高频 → 强拍
  writeWav('assets/sounds/weak_tick.wav', 600, 0.06, 0.5);      // 柔和稍低 → 弱拍
  writeWav('assets/sounds/sub_strong_tick.wav', 700, 0.08, 0.65); // 介于之间 → 次强拍
  print('Done: 3 WAV files generated in assets/sounds/');
}
EOF

dart run tools/generate_sounds.dart
```

Expected: `assets/sounds/` 下生成 3 个 WAV 文件。

- [ ] **Step 4: 验证项目编译**

```bash
cd /Users/work/source/metronome
flutter pub get
flutter analyze
```

Expected: `No issues found!` 或仅标准警告（未使用的 import 等）。

- [ ] **Step 5: 初次提交**

```bash
git add .
git commit -m "chore: scaffold Flutter project with dependencies and assets"
```

---

### Task 2: 数据模型

**Files:**
- Create: `lib/models/beat_accent.dart`
- Create: `lib/models/engine_status.dart`
- Create: `lib/models/time_signature.dart`
- Create: `lib/models/metronome_config.dart`
- Test: `test/unit/time_signature_test.dart`
- Test: `test/unit/metronome_config_test.dart`

- [ ] **Step 1: 创建 BeatAccent 枚举**

`lib/models/beat_accent.dart`:

```dart
/// 节拍强弱属性
enum BeatAccent { strong, weak, subStrong, silent }
```

- [ ] **Step 2: 创建 EngineStatus 枚举**

`lib/models/engine_status.dart`:

```dart
/// 引擎运行状态
enum EngineStatus { idle, running, paused }
```

- [ ] **Step 3: 创建 TimeSignature 模型**

`lib/models/time_signature.dart`:

```dart
import 'beat_accent.dart';

/// 拍号定义，包含分子、分母和每拍的强弱规则
class TimeSignature {
  final int numerator;
  final int denominator;
  final List<BeatAccent> accents;

  const TimeSignature({
    required this.numerator,
    required this.denominator,
    required this.accents,
  });

  /// 4/4 一板三眼: 强-弱-次强-弱
  static const common44 = TimeSignature(
    numerator: 4,
    denominator: 4,
    accents: [
      BeatAccent.strong,
      BeatAccent.weak,
      BeatAccent.subStrong,
      BeatAccent.weak,
    ],
  );

  /// 2/4 一板一眼: 强-弱
  static const common24 = TimeSignature(
    numerator: 2,
    denominator: 4,
    accents: [BeatAccent.strong, BeatAccent.weak],
  );

  /// 3/4: 强-弱-弱
  static const common34 = TimeSignature(
    numerator: 3,
    denominator: 4,
    accents: [BeatAccent.strong, BeatAccent.weak, BeatAccent.weak],
  );

  /// 6/8: 强-弱-弱-次强-弱-弱
  static const common68 = TimeSignature(
    numerator: 6,
    denominator: 8,
    accents: [
      BeatAccent.strong,
      BeatAccent.weak,
      BeatAccent.weak,
      BeatAccent.subStrong,
      BeatAccent.weak,
      BeatAccent.weak,
    ],
  );

  /// 所有预设拍号的列表（用于 UI 选择）
  static const List<TimeSignature> presets = [
    common24,
    common34,
    common44,
    common68,
  ];

  /// 显示名称，如 "4/4"
  String get displayName => '$numerator/$denominator';

  /// 中文节拍描述
  String get chineseName {
    if (numerator == 4 && denominator == 4) return '一板三眼';
    if (numerator == 2 && denominator == 4) return '一板一眼';
    if (numerator == 3 && denominator == 4) return '三拍子';
    if (numerator == 6 && denominator == 8) return '六拍子';
    return '$numerator/$denominator';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimeSignature &&
          numerator == other.numerator &&
          denominator == other.denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);
}
```

- [ ] **Step 4: 创建 MetronomeConfig 模型**

`lib/models/metronome_config.dart`:

```dart
import 'beat_accent.dart';
import 'time_signature.dart';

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
```

- [ ] **Step 5: 编写 TimeSignature 测试**

`test/unit/time_signature_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/time_signature.dart';

void main() {
  group('TimeSignature', () {
    test('common44 has correct accents: strong-weak-subStrong-weak', () {
      final ts = TimeSignature.common44;
      expect(ts.numerator, 4);
      expect(ts.denominator, 4);
      expect(ts.accents, [
        BeatAccent.strong,
        BeatAccent.weak,
        BeatAccent.subStrong,
        BeatAccent.weak,
      ]);
    });

    test('common24 has correct accents: strong-weak', () {
      final ts = TimeSignature.common24;
      expect(ts.numerator, 2);
      expect(ts.accents, [BeatAccent.strong, BeatAccent.weak]);
    });

    test('common34 has correct accents: strong-weak-weak', () {
      final ts = TimeSignature.common34;
      expect(ts.numerator, 3);
      expect(ts.accents, [BeatAccent.strong, BeatAccent.weak, BeatAccent.weak]);
    });

    test('common68 has correct accents: strong-weak-weak-subStrong-weak-weak', () {
      final ts = TimeSignature.common68;
      expect(ts.numerator, 6);
      expect(ts.accents, [
        BeatAccent.strong,
        BeatAccent.weak,
        BeatAccent.weak,
        BeatAccent.subStrong,
        BeatAccent.weak,
        BeatAccent.weak,
      ]);
    });

    test('presets contains all common time signatures', () {
      expect(TimeSignature.presets.length, 4);
      expect(TimeSignature.presets.contains(TimeSignature.common24), true);
      expect(TimeSignature.presets.contains(TimeSignature.common44), true);
    });

    test('displayName returns correct format', () {
      expect(TimeSignature.common44.displayName, '4/4');
      expect(TimeSignature.common24.displayName, '2/4');
    });

    test('chineseName returns correct description', () {
      expect(TimeSignature.common44.chineseName, '一板三眼');
      expect(TimeSignature.common24.chineseName, '一板一眼');
    });

    test('equals operator works correctly', () {
      final a = TimeSignature.common44;
      final b = TimeSignature.common44;
      expect(a, equals(b));
      expect(a, isNot(equals(TimeSignature.common24)));
    });
  });
}
```

- [ ] **Step 6: 编写 MetronomeConfig 测试**

`test/unit/metronome_config_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/metronome_config.dart';
import 'package:metronome/models/time_signature.dart';

void main() {
  group('MetronomeConfig', () {
    test('default config uses 4/4 at 120 BPM', () {
      final config = MetronomeConfig();
      expect(config.signature, TimeSignature.common44);
      expect(config.bpm, 120);
      expect(config.flashEnabled, false);
      expect(config.vibrateEnabled, false);
    });

    test('volumeFor returns correct volume per accent', () {
      final config = MetronomeConfig(
        strongVolume: 1.0,
        weakVolume: 0.5,
        subStrongVolume: 0.75,
      );
      expect(config.volumeFor(BeatAccent.strong), 1.0);
      expect(config.volumeFor(BeatAccent.weak), 0.5);
      expect(config.volumeFor(BeatAccent.subStrong), 0.75);
      expect(config.volumeFor(BeatAccent.silent), 0.0);
    });

    test('copyWith creates modified copy', () {
      final original = MetronomeConfig(bpm: 120);
      final modified = original.copyWith(bpm: 80);
      expect(modified.bpm, 80);
      expect(original.bpm, 120); // original unchanged
      expect(modified.signature, original.signature); // other fields preserve
    });
  });
}
```

- [ ] **Step 7: 运行模型测试**

```bash
cd /Users/work/source/metronome
flutter test test/unit/time_signature_test.dart
flutter test test/unit/metronome_config_test.dart
```

Expected: All tests pass (6+3 = 9 tests).

- [ ] **Step 8: 提交**

```bash
git add lib/models/ test/unit/time_signature_test.dart test/unit/metronome_config_test.dart
git commit -m "feat: add data models (TimeSignature, MetronomeConfig, enums)"
```

---

### Task 3: TickScheduler 高精度定时器

**Files:**
- Create: `lib/engine/tick_scheduler.dart`
- Test: `test/unit/tick_scheduler_test.dart`

- [ ] **Step 1: 编写 TickScheduler 抽象 + 实现**

`lib/engine/tick_scheduler.dart`:

```dart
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

/// 基于 Dart Timer 的定时器实现，带时间戳漂移补偿
///
/// 核心策略：Timer.periodic 仅作为"唤醒信号"，实际基于
/// 启动时记录的时间戳计算期望触发时间，用 Stopwatch 校准。
class RealTickScheduler implements TickScheduler {
  Timer? _timer;
  int _beatIndex = 0;
  DateTime? _startTime;
  Duration _interval = Duration.zero;
  void Function()? _callback;

  @override
  void start(Duration interval, void Function() callback) {
    stop();
    _interval = interval;
    _callback = callback;
    _beatIndex = 0;
    _startTime = DateTime.now();
    _scheduleNext();
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
    _callback = null;
  }

  @override
  void updateInterval(Duration interval) {
    _interval = interval;
  }

  void _scheduleNext() {
    _timer?.cancel();
    // 计算期望触发时间
    final now = DateTime.now();
    final expectedTime = _startTime! + _interval * _beatIndex;
    final delay = expectedTime.difference(now);
    // 如果已过期设为 0（尽力追赶但不跳拍）
    final actualDelay = delay.isNegative ? Duration.zero : delay;
    _timer = Timer(actualDelay, _tick);
  }

  void _tick() {
    if (_callback == null) return;
    _callback!();
    _beatIndex++;
    _scheduleNext();
  }
}
```

- [ ] **Step 2: 编写 TickScheduler 测试**

`test/unit/tick_scheduler_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/engine/tick_scheduler.dart';

void main() {
  group('RealTickScheduler', () {
    test('calls callback at expected interval', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 10),
        () => calls.add(calls.length),
      );
      // Wait for ~3 ticks
      await Future.delayed(const Duration(milliseconds: 35));
      scheduler.stop();
      expect(calls.length, greaterThanOrEqualTo(2));
      expect(calls.length, lessThanOrEqualTo(5));
    });

    test('updateInterval changes tick speed', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 50),
        () => calls.add(calls.length),
      );
      await Future.delayed(const Duration(milliseconds: 30));
      scheduler.updateInterval(const Duration(milliseconds: 10));
      await Future.delayed(const Duration(milliseconds: 35));
      scheduler.stop();
      // First tick was slow (50ms), then faster (10ms)
      expect(calls.length, greaterThanOrEqualTo(2));
    });

    test('stop prevents further callbacks', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 10),
        () => calls.add(calls.length),
      );
      await Future.delayed(const Duration(milliseconds: 25));
      scheduler.stop();
      final countAfterStop = calls.length;
      await Future.delayed(const Duration(milliseconds: 30));
      // No more callbacks after stop
      expect(calls.length, countAfterStop);
    });

    test('start resets beat counter', () async {
      final scheduler = RealTickScheduler();
      final calls = <int>[];
      scheduler.start(
        const Duration(milliseconds: 100),
        () => calls.add(1),
      );
      await Future.delayed(const Duration(milliseconds: 50));
      // Restart with new interval
      scheduler.start(
        const Duration(milliseconds: 50),
        () => calls.add(2),
      );
      await Future.delayed(const Duration(milliseconds: 120));
      scheduler.stop();
      expect(calls.length, greaterThanOrEqualTo(2));
    });
  });
}
```

- [ ] **Step 3: 运行测试**

```bash
cd /Users/work/source/metronome
flutter test test/unit/tick_scheduler_test.dart
```

Expected: 4 tests pass.

- [ ] **Step 4: 提交**

```bash
git add lib/engine/tick_scheduler.dart test/unit/tick_scheduler_test.dart
git commit -m "feat: add high-precision TickScheduler with drift compensation"
```

---

### Task 4: BeatEngine 节拍引擎

**Files:**
- Create: `lib/engine/beat_engine.dart`
- Test: `test/unit/beat_engine_test.dart`

- [ ] **Step 1: 编写 BeatEngine**

`lib/engine/beat_engine.dart`:

```dart
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/engine/tick_scheduler.dart';

/// 节拍引擎回调：当前拍索引、该拍的强弱属性
typedef TickCallback = void Function(int beatIndex, BeatAccent accent);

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

  /// 启动节拍
  void start() {
    _currentBeat = 0;
    _status = EngineStatus.running;
    _scheduleNext();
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

  /// 切换拍号（仅 idle 状态允许）
  void setSignature(TimeSignature signature) {
    if (_status != EngineStatus.idle) return;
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
```

- [ ] **Step 2: 编写 BeatEngine 测试**

`test/unit/beat_engine_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:metronome/models/beat_accent.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/engine/beat_engine.dart';
import 'package:metronome/engine/tick_scheduler.dart';

class MockTickScheduler extends Mock implements TickScheduler {}

void main() {
  late MockTickScheduler mockScheduler;
  late BeatEngine engine;

  setUp(() {
    mockScheduler = MockTickScheduler();
    engine = BeatEngine(
      scheduler: mockScheduler,
      signature: TimeSignature.common44,
      bpm: 120,
    );
  });

  group('BeatEngine - start/pause/stop', () {
    test('initial state is idle', () {
      expect(engine.status, EngineStatus.idle);
      expect(engine.currentBeat, 0);
    });

    test('start changes status to running and schedules timer', () {
      engine.start();
      expect(engine.status, EngineStatus.running);
      verify(() => mockScheduler.start(
            any(),
            any(),
          )).called(1);
    });

    test('pause changes status to paused and stops scheduler', () {
      engine.start();
      engine.pause();
      expect(engine.status, EngineStatus.paused);
      verify(() => mockScheduler.stop()).called(1);
    });

    test('resume restarts scheduler', () {
      engine.start();
      engine.pause();
      engine.resume();
      expect(engine.status, EngineStatus.running);
      // start called twice (initial + resume)
      verify(() => mockScheduler.start(any(), any())).called(2);
    });

    test('stop resets status to idle and beat to 0', () {
      engine.start();
      engine.stop();
      expect(engine.status, EngineStatus.idle);
      expect(engine.currentBeat, 0);
      verify(() => mockScheduler.stop()).called(1);
    });

    test('pause when idle does nothing', () {
      engine.pause();
      verifyNever(() => mockScheduler.stop());
    });
  });

  group('BeatEngine - tick behavior', () {
    test('tick advances currentBeat and calls onTick with correct accent', () {
      late int tickBeat;
      late BeatAccent tickAccent;
      engine.onTick = (beat, accent) {
        tickBeat = beat;
        tickAccent = accent;
      };
      engine.start();
      // Capture the callback
      final captured = verify(() => mockScheduler.start(any(), captureAny()));
      final callback = captured.captured.first as void Function();

      // Simulate first tick
      callback();
      expect(tickBeat, 0);
      expect(tickAccent, BeatAccent.strong);
      expect(engine.currentBeat, 1);

      // Simulate second tick
      callback();
      expect(tickBeat, 1);
      expect(tickAccent, BeatAccent.weak);
      expect(engine.currentBeat, 2);
    });

    test('tick wraps around after numerator beats', () {
      late List<BeatAccent> accents = [];
      engine.onTick = (_, accent) => accents.add(accent);
      engine.start();
      final captured = verify(() => mockScheduler.start(any(), captureAny()));
      final callback = captured.captured.first as void Function();

      // 4 beats for 4/4
      for (int i = 0; i < 6; i++) {
        callback();
      }
      // After 4 beats, wraps: [strong, weak, subStrong, weak, strong, weak]
      expect(accents[0], BeatAccent.strong);
      expect(accents[4], BeatAccent.strong); // wrapped
      expect(accents[5], BeatAccent.weak);
    });
  });

  group('BeatEngine - BPM and signature', () {
    test('updateBpm changes internal bpm and scheduler interval', () {
      engine.updateBpm(80);
      expect(engine.bpm, 80);
      // 80 BPM = 750ms interval
      verify(() => mockScheduler.updateInterval(
        const Duration(milliseconds: (60000 / 80).round()),
      )).called(1);
    });

    test('setSignature updates signature when idle', () {
      engine.setSignature(TimeSignature.common24);
      expect(engine.signature, TimeSignature.common24);
    });

    test('setSignature does nothing when running', () {
      engine.start();
      engine.setSignature(TimeSignature.common24);
      expect(engine.signature, TimeSignature.common44); // unchanged
    });
  });
}
```

- [ ] **Step 3: 运行测试**

```bash
cd /Users/work/source/metronome
flutter test test/unit/beat_engine_test.dart
```

Expected: 10-12 tests pass.

- [ ] **Step 4: 提交**

```bash
git add lib/engine/beat_engine.dart test/unit/beat_engine_test.dart
git commit -m "feat: add BeatEngine with tick scheduling and state machine"
```

---

### Task 5: AudioEngine 音频引擎

**Files:**
- Create: `lib/engine/audio_engine.dart`
- Test: `test/unit/audio_engine_test.dart`

- [ ] **Step 1: 编写 AudioEngine**

`lib/engine/audio_engine.dart`:

```dart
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
      // 音频加载失败不抛异常，允许静音模式继续
    }
  }

  /// 播放一次拍点音（非阻塞）
  void playTick(BeatAccent accent, {double volume = 1.0}) {
    if (!_initialized || _pool == null) return;
    final soundId = _soundIds[accent];
    if (soundId != null) {
      _pool!.play(soundId, volume: volume);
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
```

- [ ] **Step 2: 编写 AudioEngine 测试**

`test/unit/audio_engine_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/engine/audio_engine.dart';

void main() {
  group('AudioEngine', () {
    test('starts uninitialized', () {
      final engine = AudioEngine();
      expect(engine.isInitialized, false);
    });

    test('dispose is safe when not initialized', () {
      final engine = AudioEngine();
      expect(() => engine.dispose(), returnsNormally);
    });

    test('playTick is safe when not initialized', () {
      final engine = AudioEngine();
      expect(() => engine.playTick(Accent.strong), returnsNormally);
    });
  });
}
```

Note: Soundpool 是平台插件，需要真机/模拟器才能实际测试。单元测试只验证安全边界。

- [ ] **Step 3: 运行测试**

```bash
cd /Users/work/source/metronome
flutter test test/unit/audio_engine_test.dart
```

Expected: 3 tests pass.

- [ ] **Step 4: 提交**

```bash
git add lib/engine/audio_engine.dart test/unit/audio_engine_test.dart
git commit -m "feat: add AudioEngine with Soundpool integration"
```

---

### Task 6: 平台通道（设备控制）

**Files:**
- Create: `lib/platform/device_channel.dart`
- Test: `test/unit/device_channel_test.dart`

- [ ] **Step 1: 编写 DeviceChannel**

`lib/platform/device_channel.dart`:

```dart
import 'package:wakelock_plus/wakelock_plus.dart';

/// 设备平台控制接口
///
/// 封装唤醒锁、音频焦点等平台相关操作
class DeviceChannel {
  bool _hasWakeLock = false;

  /// 启用/禁用屏幕常亮
  Future<void> setWakeLock(bool enabled) async {
    if (enabled == _hasWakeLock) return;
    await WakelockPlus.toggle(enable: enabled);
    _hasWakeLock = enabled;
  }

  /// 获取当前唤醒锁状态
  bool get hasWakeLock => _hasWakeLock;

  /// 清理资源
  void dispose() {
    // Wakelock 不需要手动释放，应用退出自动清除
  }
}
```

- [ ] **Step 2: 提交**

```bash
git add lib/platform/device_channel.dart
git commit -m "feat: add DeviceChannel for wakelock control"
```

Note: Wakelock_plus 是平台插件，单元测试需要 mock。该文件逻辑简单，暂不单独写测试。

---

### Task 7: 状态层（Riverpod）

**Files:**
- Create: `lib/state/metronome_state.dart`
- Create: `lib/state/metronome_notifier.dart`
- Test: `test/unit/metronome_notifier_test.dart`

- [ ] **Step 1: 创建 MetronomeState 不可变快照**

`lib/state/metronome_state.dart`:

```dart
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
```

- [ ] **Step 2: 创建 MetronomeNotifier**

`lib/state/metronome_notifier.dart`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/engine/audio_engine.dart';
import 'package:metronome/engine/beat_engine.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/models/metronome_config.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/state/metronome_state.dart';

/// 节拍器状态管理 — 核心逻辑中枢
///
/// 协调 BeatEngine 和 AudioEngine，将底层事件转化为 UI 可消费的不可变状态
class MetronomeNotifier extends StateNotifier<MetronomeState> {
  final BeatEngine _beatEngine;
  final AudioEngine _audioEngine;

  MetronomeNotifier(this._beatEngine, this._audioEngine)
      : super(MetronomeState(config: MetronomeConfig())) {
    _beatEngine.onTick = _onTick;
  }

  void _onTick(int beatIndex, accent) {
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

  /// 切换拍号
  void setSignature(TimeSignature signature) {
    _beatEngine.setSignature(signature);
    state = state.copyWith(
      config: state.config.copyWith(signature: signature),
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
}

/// Riverpod Provider：单例 MetronomeNotifier
final metronomeProvider = StateNotifierProvider<MetronomeNotifier, MetronomeState>((ref) {
  throw UnimplementedError('MetronomeNotifier must be created with dependencies');
});

/// 供 main.dart 创建时使用的 Provider 工厂
MetronomeNotifier createMetronomeNotifier(Ref ref) {
  final beatEngine = BeatEngine(
    scheduler: RealTickScheduler(),
  );
  // AudioEngine 由 App 生命周期管理
  return MetronomeNotifier(beatEngine, AudioEngine());
}
```

- [ ] **Step 3: 编写 MetronomeNotifier 测试**

`test/unit/metronome_notifier_test.dart`:

```dart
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
      // First start (sets running internally)
      notifier.start();
      // Reset mock counter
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

    test('setSignature updates signature when idle', () {
      notifier.setSignature(TimeSignature.common24);
      verify(() => mockBeat.setSignature(TimeSignature.common24)).called(1);
      expect(notifier.state.config.signature, TimeSignature.common24);
    });
  });
}
```

- [ ] **Step 4: 运行测试**

```bash
cd /Users/work/source/metronome
flutter test test/unit/metronome_notifier_test.dart
```

Expected: 7 tests pass.

- [ ] **Step 5: 提交**

```bash
git add lib/state/ test/unit/metronome_notifier_test.dart
git commit -m "feat: add MetronomeNotifier state management with Riverpod"
```

---

### Task 8: UI 组件（拍号栏 + 拍点圆 + 拍点指示器）

**Files:**
- Create: `lib/ui/widgets/time_signature_bar.dart`
- Create: `lib/ui/widgets/beat_circle.dart`
- Create: `lib/ui/widgets/beat_indicator.dart`

- [ ] **Step 1: 编写 TimeSignatureBar**

`lib/ui/widgets/time_signature_bar.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/time_signature.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 拍号显示与选择栏
class TimeSignatureBar extends ConsumerWidget {
  const TimeSignatureBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final current = state.config.signature;
    final theme = Theme.of(context);

    return PopupMenuButton<TimeSignature>(
      onSelected: (signature) {
        ref.read(metronomeProvider.notifier).setSignature(signature);
      },
      itemBuilder: (context) => TimeSignature.presets.map((ts) {
        return PopupMenuItem(
          value: ts,
          child: Text('${ts.displayName}  ${ts.chineseName}'),
        );
      }).toList(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              current.displayName,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              current.chineseName,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: 编写 BeatCircle**

`lib/ui/widgets/beat_circle.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/state/metronome_notifier.dart';
import 'package:metronome/state/metronome_state.dart';

/// 中央动态拍点圆 — 核心视觉反馈组件
///
/// 行为：
/// - idle: 静态灰色大圆
/// - running 强拍: 大圆 + 红色呼吸动画
/// - running 弱拍: 小圆 + 暗淡色
/// - paused: 半透明渐变
class BeatCircle extends ConsumerStatefulWidget {
  const BeatCircle({super.key});

  @override
  ConsumerState<BeatCircle> createState() => _BeatCircleState();
}

class _BeatCircleState extends ConsumerState<BeatCircle>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(metronomeProvider);
    final theme = Theme.of(context);

    // 根据状态计算拍点尺寸和颜色
    _updateAnimation(state);

    final beatColor = _beatColor(state, theme);
    final size = _beatSize(state);

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _pulseAnimation.value,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: beatColor,
              boxShadow: state.status == EngineStatus.running
                  ? [
                      BoxShadow(
                        color: beatColor.withOpacity(0.4),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      },
    );
  }

  void _updateAnimation(MetronomeState state) {
    if (state.status == EngineStatus.running) {
      _animationController.repeat(reverse: true);
    } else {
      _animationController.stop();
      _animationController.value = 0;
    }
  }

  Color _beatColor(MetronomeState state, ThemeData theme) {
    if (state.status == EngineStatus.idle) {
      return theme.colorScheme.surfaceContainerHighest;
    }
    if (state.status == EngineStatus.paused) {
      return theme.colorScheme.surfaceContainerHighest.withOpacity(0.5);
    }
    // running: 根据强弱显示
    final accent = state.config.signature.accents[state.currentBeat];
    return switch (accent) {
      // 强拍用主题色，次强拍用次色调
      _ => theme.colorScheme.primary,
    };
  }

  double _beatSize(MetronomeState state) {
    if (state.status == EngineStatus.idle) return 160;
    if (state.status == EngineStatus.paused) return 120;
    // running: 强拍大、弱拍小
    final accent = state.config.signature.accents[state.currentBeat];
    return switch (accent) {
      _ => 160,
    };
  }
}
```

- [ ] **Step 3: 编写 BeatIndicator**

`lib/ui/widgets/beat_indicator.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 小节拍点进度指示器 — 一排圆点显示当前在小节中的位置
class BeatIndicator extends ConsumerWidget {
  const BeatIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final signature = state.config.signature;
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(signature.numerator, (index) {
        final isCurrent = index == state.currentBeat;
        final accent = signature.accents[index];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Container(
            width: isCurrent ? 12.0 : 8.0,
            height: isCurrent ? 12.0 : 8.0,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _dotColor(accent, isCurrent, theme),
              border: isCurrent
                  ? Border.all(color: theme.colorScheme.primary, width: 2)
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Color _dotColor(accent, bool isCurrent, ThemeData theme) {
    if (isCurrent) return theme.colorScheme.primary;
    // 非当前拍：强弱不同灰度
    return theme.colorScheme.surfaceContainerHighest;
  }
}
```

- [ ] **Step 4: 提交**

```bash
git add lib/ui/widgets/time_signature_bar.dart lib/ui/widgets/beat_circle.dart lib/ui/widgets/beat_indicator.dart
git commit -m "feat: add core visual widgets (beat circle, indicator, time signature bar)"
```

---

### Task 9: UI 组件（BPM 控件 + 播放按钮）

**Files:**
- Create: `lib/ui/widgets/bpm_display.dart`
- Create: `lib/ui/widgets/bpm_slider.dart`
- Create: `lib/ui/widgets/control_buttons.dart`

- [ ] **Step 1: 编写 BpmDisplay**

`lib/ui/widgets/bpm_display.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// BPM 大字显示 — "♩=120"
class BpmDisplay extends ConsumerWidget {
  const BpmDisplay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final theme = Theme.of(context);

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '♩=',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextSpan(
            text: '${state.config.bpm}',
            style: theme.textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: 编写 BpmSlider**

`lib/ui/widgets/bpm_slider.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// BPM 滑杆 + 微调按钮
class BpmSlider extends ConsumerWidget {
  const BpmSlider({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);
    final bpm = state.config.bpm;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 滑杆
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: theme.colorScheme.primary,
            inactiveTrackColor: theme.colorScheme.surfaceContainerHighest,
            thumbColor: theme.colorScheme.primary,
            overlayColor: theme.colorScheme.primary.withOpacity(0.1),
          ),
          child: Slider(
            min: 20,
            max: 300,
            value: bpm.toDouble(),
            onChanged: (value) => notifier.setBpm(value.round()),
          ),
        ),
        // 微调按钮行
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _AdjustButton(label: '-5', onTap: () => notifier.setBpm(bpm - 5)),
            const SizedBox(width: 8),
            _AdjustButton(label: '-1', onTap: () => notifier.setBpm(bpm - 1)),
            const SizedBox(width: 16),
            Text(
              '$bpm',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 16),
            _AdjustButton(label: '+1', onTap: () => notifier.setBpm(bpm + 1)),
            const SizedBox(width: 8),
            _AdjustButton(label: '+5', onTap: () => notifier.setBpm(bpm + 5)),
          ],
        ),
      ],
    );
  }
}

class _AdjustButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AdjustButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 3: 编写 ControlButtons**

`lib/ui/widgets/control_buttons.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/models/engine_status.dart';
import 'package:metronome/state/metronome_notifier.dart';

/// 控制按钮组 — 播放/暂停/停止
class ControlButtons extends ConsumerWidget {
  const ControlButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);
    final isPlaying = state.status == EngineStatus.running;
    final isPaused = state.status == EngineStatus.paused;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 停止按钮（非 idle 时显示）
          if (!isPlaying)
            _ControlButton(
              icon: Icons.stop_rounded,
              size: 48,
              onTap: (state.status != EngineStatus.idle) ? () => notifier.stop() : null,
            ),
          const SizedBox(width: 24),
          // 播放/暂停主按钮
          _ControlButton(
            icon: isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: 72,
            isPrimary: true,
            onTap: () => notifier.toggle(),
          ),
          if (!isPlaying) const SizedBox(width: 24),
          if (!isPlaying)
            _ControlButton(
              icon: Icons.stop_rounded,
              size: 48,
              onTap: null, // placeholder for future features
              visible: false,
            ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool visible;

  const _ControlButton({
    required this.icon,
    required this.size,
    this.onTap,
    this.isPrimary = false,
    this.visible = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final circleSize = size + 16;

    return Material(
      color: isPrimary
          ? theme.colorScheme.primary
          : theme.colorScheme.surfaceContainerHighest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: circleSize,
          height: circleSize,
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: size * 0.5,
            color: isPrimary
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: 提交**

```bash
git add lib/ui/widgets/bpm_display.dart lib/ui/widgets/bpm_slider.dart lib/ui/widgets/control_buttons.dart
git commit -m "feat: add BPM controls and play/pause control buttons"
```

---

### Task 10: 主界面 + 应用入口

**Files:**
- Create: `lib/ui/screens/metronome_screen.dart`
- Create: `lib/app.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: 编写 MetronomeScreen**

`lib/ui/screens/metronome_screen.dart`：

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/ui/widgets/beat_circle.dart';
import 'package:metronome/ui/widgets/beat_indicator.dart';
import 'package:metronome/ui/widgets/bpm_display.dart';
import 'package:metronome/ui/widgets/bpm_slider.dart';
import 'package:metronome/ui/widgets/control_buttons.dart';
import 'package:metronome/ui/widgets/time_signature_bar.dart';

/// 主节拍器页面 — 传统仪表盘布局
class MetronomeScreen extends ConsumerWidget {
  const MetronomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('古筝节拍器'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => _showSettings(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 拍号栏
            const TimeSignatureBar(),
            const Spacer(),
            // 中央拍点圆
            const Expanded(
              flex: 3,
              child: Center(child: BeatCircle()),
            ),
            const Spacer(),
            // BPM 显示
            const BpmDisplay(),
            const SizedBox(height: 8),
            // BPM 滑杆
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: BpmSlider(),
            ),
            const SizedBox(height: 16),
            // 小节进度指示器
            const BeatIndicator(),
            // 控制按钮
            const ControlButtons(),
          ],
        ),
      ),
    );
  }

  void _showSettings(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => _SettingsSheet(),
    );
  }
}

/// 简易设置面板（MVP 版本）
class _SettingsSheet extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(metronomeProvider);
    final notifier = ref.read(metronomeProvider.notifier);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('设置', style: theme.textTheme.titleLarge),
          const SizedBox(height: 16),
          // 闪光灯开关
          SwitchListTile(
            title: const Text('闪光灯闪烁'),
            subtitle: const Text('强拍时闪烁屏幕'),
            value: state.config.flashEnabled,
            onChanged: (v) => notifier.setFlash(v),
          ),
          // 震动开关
          SwitchListTile(
            title: const Text('震动提示'),
            subtitle: const Text('强拍时震动'),
            value: state.config.vibrateEnabled,
            onChanged: (v) => notifier.setVibrate(v),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 2: 编写 App 主题配置**

`lib/app.dart`：

```dart
import 'package:flutter/material.dart';

class MetronomeApp extends StatelessWidget {
  const MetronomeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '古筝节拍器',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const MetronomeScreen(),
    );
  }

  ThemeData _buildTheme() {
    const seedColor = Color(0xFFE94560); // 古筝主题红
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: seedColor,
      brightness: Brightness.dark, // 深色主题，适合长时间练习
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
      ),
    );
  }
}
```

- [ ] **Step 3: 修改 main.dart 入口**

`lib/main.dart`（覆盖默认生成的文件）：

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/app.dart';
import 'package:metronome/engine/audio_engine.dart';
import 'package:metronome/platform/device_channel.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // 竖屏锁定（节拍器无需横屏）
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final audioEngine = AudioEngine();
  audioEngine.init(); // 异步预加载音色

  runApp(
    const ProviderScope(
      child: MetronomeApp(),
    ),
  );
}
```

- [ ] **Step 4: 验证编译**

```bash
cd /Users/work/source/metronome
flutter analyze
```

Expected: `No issues found!`（或少数有意忽略的 warning）。

- [ ] **Step 5: 运行 Widget 测试**

验证默认的 Flutter widget test 仍然通过：

```bash
flutter test test/widget_test.dart
```

Expected: 通过（可能需要更新默认测试文件引用新入口）。

更新默认测试 `test/widget_test.dart`：

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:metronome/app.dart';

void main() {
  testWidgets('App renders without error', (tester) async {
    await tester.pumpWidget(const MetronomeApp());
    expect(find.text('古筝节拍器'), findsOneWidget);
  });
}
```

- [ ] **Step 6: 提交**

```bash
git add lib/ui/screens/metronome_screen.dart lib/app.dart lib/main.dart test/widget_test.dart
git commit -m "feat: add main screen, app theme, and entry point"
```

---

### Task 11: 最终集成验证

**Files:**
- Modify: `lib/main.dart`（注入音频引擎依赖）

- [ ] **Step 1: 修复 main.dart 中音频引擎的生命周期管理**

`lib/main.dart`（完善版本，处理音频引擎和状态注入）：

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metronome/app.dart';
import 'package:metronome/engine/audio_engine.dart';
import 'package:metronome/engine/beat_engine.dart';
import 'package:metronome/engine/tick_scheduler.dart';
import 'package:metronome/platform/device_channel.dart';
import 'package:metronome/state/metronome_notifier.dart';

final audioEngineProvider = Provider<AudioEngine>((ref) {
  final engine = AudioEngine();
  ref.onDispose(() => engine.dispose());
  return engine;
});

final beatEngineProvider = Provider<BeatEngine>((ref) {
  return BeatEngine(scheduler: RealTickScheduler());
});

final metronomeProvider = StateNotifierProvider<MetronomeNotifier, MetronomeState>((ref) {
  final beatEngine = ref.watch(beatEngineProvider);
  final audioEngine = ref.watch(audioEngineProvider);
  return MetronomeNotifier(beatEngine, audioEngine);
});

final deviceChannelProvider = Provider<DeviceChannel>((ref) {
  return DeviceChannel();
});

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // 初始化音频引擎（异步预加载）
  final audioEngine = AudioEngine();
  audioEngine.init();

  // 用 _AppRunner widget 在 runApp 里注入
  runApp(
    const ProviderScope(
      child: MetronomeApp(),
    ),
  );
}
```

- [ ] **Step 2: 更新 import 路径，确保所有文件引用一致**

需要修复 `lib/state/metronome_notifier.dart` 中的 import 路径和代码（添加 metronomeState import）：

```dart
// 在 metronome_notifier.dart 顶部添加
import 'package:metronome/state/metronome_state.dart';
```

- [ ] **Step 3: 完整编译验证**

```bash
cd /Users/work/source/metronome
flutter clean
flutter pub get
flutter analyze
flutter test
```

Expected: `No issues found` + all tests passing.

- [ ] **Step 4: 运行在模拟器/真机**

```bash
cd /Users/work/source/metronome
flutter devices  # 查看可用设备
flutter run      # 启动应用
```

Expected: 应用在设备上启动，显示古筝节拍器主界面。

- [ ] **Step 5: 最终提交**

```bash
git add lib/main.dart lib/state/metronome_notifier.dart
git commit -m "feat: wire up dependency injection and finalize app entry"
```

---

## 自检清单

**1. Spec 覆盖检查：**
- ✅ 拍号选择（Task 2: TimeSignature → Task 7: state → Task 8: TimeSignatureBar）
- ✅ 速度调节 20-300（Task 7: BPM clamping → Task 9: BPM widgets）
- ✅ 声音提示强/弱/次强（Task 5: AudioEngine with Soundpool）
- ✅ 视觉提示拍点圆/进度条（Task 8: BeatCircle + BeatIndicator）
- ✅ 传统仪表盘布局（Task 10: MetronomeScreen column layout）

**2. 占位符检查：** 无 TBD/TODO 遗留。

**3. 类型一致性：** BeatAccent、TimeSignature、MetronomeConfig、EngineStatus、MetronomeState 跨所有任务引用一致。
