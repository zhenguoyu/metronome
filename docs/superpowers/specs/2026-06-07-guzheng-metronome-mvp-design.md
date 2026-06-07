# 古筝节拍器 MVP 设计文档

**日期**: 2026-06-07
**来源**: prd.md 需求文档
**版本**: V1.0 MVP（极简验证版）

---

## 1. 概述

### 1.1 目标
开发古筝节拍器 MVP 版本，验证核心技术可行性（音频精度、节拍稳定性）。只做核心节拍功能，后续迭代逐步加入练习记录、模板库、教师端等。

### 1.2 MVP 范围
- ✅ 拍号选择（2/4、3/4、4/4，含预设强弱规则）
- ✅ 速度调节（20-300 BPM，滑块 + ±1/±5 微调）
- ✅ 声音提示（强拍/弱拍/次强拍不同音色）
- ✅ 视觉提示（中央拍点圆闪烁、小节进度指示）
- ❌ 散板、混合拍号 → 后续版本
- ❌ 速度渐变 → 后续版本
- ❌ 细分节奏型、A-B 循环 → 后续版本
- ❌ 练习记录、模板库、教师端 → 后续版本
- ❌ 跟练评分 → PRD 标注为后期迭代

---

## 2. 技术选型

| 维度 | 选择 | 理由 |
|------|------|------|
| 框架 | Flutter | 自绘引擎性能好，Dart 音频精度可控，一套代码双端 |
| 音频引擎 | Soundpool | ~10-20ms 延迟，预加载后更稳定，API 简洁 |
| 状态管理 | Riverpod | 类型安全，编译时检查，适合中等复杂度，可扩展 |
| 高精度计时 | Timer.periodic + 漂移补偿 | 用实际时间戳校准，不依赖回调间隔 |
| 主界面布局 | 传统仪表盘 | 信息层级清晰，适合初学者 |

---

## 3. 项目结构

```
metronome/
├── lib/
│   ├── main.dart                    # 入口，ProviderScope 包裹
│   ├── app.dart                     # MaterialApp 配置、主题
│   │
│   ├── ui/                          # UI 层 — 纯展示
│   │   ├── screens/
│   │   │   └── metronome_screen.dart    # 主节拍器页面
│   │   └── widgets/
│   │       ├── beat_circle.dart         # 中央拍点圆（强/弱呼吸动画）
│   │       ├── bpm_display.dart         # BPM 数字显示
│   │       ├── bpm_slider.dart          # 速度滑杆 + 微调按钮
│   │       ├── time_signature_bar.dart  # 拍号显示与切换
│   │       ├── beat_indicator.dart      # 小节拍点进度条
│   │       ├── control_buttons.dart     # 播放/暂停、循环等
│   │       └── settings_sheet.dart      # 底部弹出设置面板
│   │
│   ├── state/                       # 状态层 — Riverpod providers
│   │   ├── metronome_state.dart         # 节拍器核心状态
│   │   ├── metronome_notifier.dart      # 节拍器状态管理逻辑
│   │   ├── settings_state.dart          # 设置状态（音色、主题等）
│   │   └── audio_state.dart             # 音频引擎状态
│   │
│   ├── engine/                      # 引擎层 — 无 UI 依赖
│   │   ├── beat_engine.dart             # 节拍时序调度核心
│   │   ├── audio_engine.dart            # 音频播放封装
│   │   └── timer_scheduler.dart         # 高精度定时器
│   │
│   ├── models/                      # 数据模型
│   │   ├── time_signature.dart          # 拍号（分子/分母/强弱规则）
│   │   ├── beat_accent.dart             # 节拍强弱枚举
│   │   └── metronome_config.dart        # 节拍器配置快照
│   │
│   └── platform/                    # 平台通道
│       ├── audio_channel.dart           # Soundpool 通道
│       └── device_channel.dart          # 唤醒锁、音频焦点
│
├── assets/
│   └── sounds/                      # 预置音色文件（wav）
│       ├── strong_tick.wav
│       ├── weak_tick.wav
│       └── sub_strong_tick.wav
│
├── test/
│   ├── unit/
│   │   ├── beat_engine_test.dart
│   │   ├── time_signature_test.dart
│   │   ├── metronome_notifier_test.dart
│   │   └── audio_engine_test.dart
│   └── widget/
│       └── metronome_screen_test.dart
│
└── pubspec.yaml
```

---

## 4. 数据模型

### 4.1 BeatAccent（节拍强弱枚举）
```dart
enum BeatAccent { strong, weak, subStrong, silent }
```

### 4.2 TimeSignature（拍号）
```dart
class TimeSignature {
  final int numerator;    // 分子 (2, 3, 4, 6...)
  final int denominator;  // 分母 (4, 8...)
  final List<BeatAccent> accents;  // 每拍的强弱属性，长度 == numerator

  // 工厂方法：预置常见拍号
  factory TimeSignature.common44() =>  // 4/4: [strong, weak, subStrong, weak]
  factory TimeSignature.common24() =>  // 2/4: [strong, weak]
  factory TimeSignature.common34() =>  // 3/4: [strong, weak, weak]
  factory TimeSignature.common68() =>  // 6/8: [strong, weak, weak, subStrong, weak, weak]
}
```

### 4.3 MetronomeConfig（节拍器配置快照）
```dart
class MetronomeConfig {
  final TimeSignature signature;
  final int bpm;            // 20~300
  final String soundPreset; // "woodfish" / "electronic"
  final bool flashEnabled;
  final bool vibrateEnabled;
}
```

### 4.4 MetronomeState（不可变状态快照）
```dart
@immutable
class MetronomeState {
  final MetronomeConfig config;
  final EngineStatus status;  // idle | running | paused
  final int currentBeat;      // 当前拍位 (0-based)
  final int totalBeats;       // 累计总拍数
}
```

---

## 5. 架构设计

### 5.1 三层架构

```
┌─────────────────────────────────┐
│  UI Layer (Widgets)             │  只看状态，发指令
│  MetronomeScreen · Widgets      │
├─────────────────────────────────┤
│  State Layer (Riverpod)         │  管理数据流，协调引擎
│  MetronomeNotifier · Settings   │
├─────────────────────────────────┤
│  Engine Layer (Pure Dart)       │  高精度计时，音频播放
│  BeatEngine · AudioEngine       │
├─────────────────────────────────┤
│  Platform Channels              │
│  Soundpool · Wakelock · Focus   │
└─────────────────────────────────┘
```

**核心原则**：Engine 层独立于 Flutter Widget build 周期。音频触发和 UI 更新解耦。

### 5.2 核心数据流（一次拍点生命周期）

```
1. Timer 触发 → BeatEngine.nextBeat()
2. 计算当前拍位 & 强弱属性（currentBeat = (prevBeat + 1) % numerator）
3. 通过 callback 通知外部：
   - AudioEngine.playTick(accent)   → 播放声音
   - State 更新                     → UI rebuild（拍点圆闪烁、进度更新）
4. 漂移补偿：对比 expectedTime 与 actualNow，调整下次 Timer 间隔
```

---

## 6. 核心组件设计

### 6.1 BeatEngine（节拍引擎）

**状态机**：`idle → running → paused → running → ... → idle`

**职责**：
- 高精度 Timer 调度（Timer.periodic + 时间戳漂移补偿）
- 拍位计算和循环
- BPM 热更新（运行时不中断）
- 拍号切换（仅在 idle 状态允许）

**漂移补偿算法**：
```
expectedTime = startTime + beatIndex * (60000 / bpm)
delay = expectedTime - now
scheduleNextTick(max(0, delay))
```

### 6.2 AudioEngine（音频引擎）

**职责**：
- 预加载所有音色到 Soundpool 内存
- 根据 BeatAccent 触发对应音色播放
- 音量管理（强拍/弱拍独立音量）
- 生命周期管理（init → play → dispose）

**处理流程**：
```
init() → 加载 strong_tick.wav, weak_tick.wav, sub_strong_tick.wav
playTick(accent) → _pool.play(soundIds[accent])
dispose() → _pool.release()
```

### 6.3 MetronomeNotifier（状态管理）

**职责**：
- 持有 BeatEngine 和 AudioEngine 实例
- 暴露 MetronomeState 给 UI 层
- 处理用户交互：start / pause / stop / setBpm / setSignature

### 6.4 UI Widget 树

```
MetronomeScreen (Scaffold)
├── AppBar (标题 + 设置入口)
└── Body (Column)
    ├── TimeSignatureBar     → 拍号显示与下拉切换
    ├── BeatCircle           → 中央拍点圆（Expanded 占主要空间）
    ├── BpmDisplay           → "♩=120" 大字显示
    ├── BpmSlider            → 滑杆 + −5/−1/+1/+5 按钮
    ├── BeatIndicator        → 小节拍点进度（一排圆点）
    └── ControlButtons       → 播放/暂停按钮
```

**Widget 行为**：
- **BeatCircle**：监听 currentBeat → 强拍大圆红色呼吸，弱拍小圆暗色，无拍静态
- **BpmSlider**：拖动时实时更新显示，松手生效
- **BeatIndicator**：当前拍高亮，小节结束重置
- **ControlButtons**：根据 status 显示播放/暂停图标

---

## 7. 边界情况与错误处理

| 场景 | 处理方式 |
|------|----------|
| BPM 极值 20 | Timer 间隔 3 秒，保持 UI 响应，无假死 |
| BPM 极值 300 | Timer 间隔 200ms，验证无漏拍 |
| 快速连续点击播放/暂停 | 状态机加防抖，状态切换期间忽略重复事件 |
| 音频资源加载失败 | 显示错误提示，允许静音模式运行（仅视觉） |
| 应用切换到后台 | AppLifecycleState 监听，暂停 Timer |
| 应用回到前台 | 恢复 Timer，从暂停处继续 |
| 长时间运行 (>2h) | 漂移补偿用 int64 毫秒时间戳，定期校准 |
| 来电/音频焦点丢失 | 监听音频焦点事件，自动暂停并提示 |
| Soundpool 未初始化 | 播放前检查就绪状态，未就绪跳过音频 |

---

## 8. 测试策略

### 单元测试
| 测试目标 | 验证内容 |
|----------|----------|
| TimeSignature | 工厂方法返回正确强弱规则，自定义拍号构建 |
| BeatEngine | 启动→拍位递增→循环→暂停→恢复→停止 |
| BeatEngine 漂移 | 模拟 Timer 抖动，验证 expectedTime 计算 |
| MetronomeNotifier | start/pause/stop 状态转换，BPM 更新 |
| AudioEngine | init 加载正确 soundId，playTick/ dispose 调用 |

### Widget 测试
| 测试目标 | 验证内容 |
|----------|----------|
| MetronomeScreen | BPM 滑块拖动→显示更新，播放按钮图标切换 |

---

## 9. 依赖项（pubspec.yaml 关键依赖）

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.x     # 状态管理
  soundpool: ^2.x            # 音频播放

dev_dependencies:
  flutter_test:
    sdk: flutter
  mockito: ^5.x              # Mock 依赖
  riverpod_test: ^0.x        # Riverpod 测试工具
```

---

## 10. 后续迭代路线

- **V1.1**：散板模式、A-B 循环、细分节奏型
- **V1.2**：练习记录与统计、古筝音色包
- **V2.0**：模板库、速度渐变、混合拍号
- **V3.0**：教师端、跟练评分、多乐器

---

**决策记录**：
- 框架选型：Flutter（用户决策）
- MVP 范围：核心节拍功能（用户决策：极简验证版）
- 音频方案：Soundpool（用户决策）
- 状态管理：Riverpod（用户决策）
- 主界面布局：传统仪表盘（用户决策：方案 A）
