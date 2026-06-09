# Master Volume Gain — Design Spec

**Date:** 2026-06-09  
**Status:** Approved

## Problem

当前 `AudioEngine.playTick()` 的音量上限为 `1.0`，无法利用 soundpool 支持 `>1.0` 的增益能力，导致节拍器在嘈杂环境下音量不足。

## Goal

1. 默认音量提升到 150%（`masterVolume = 1.5`）
2. 用户可通过 UI 滑块将全局音量调节至 0–300%

## Architecture

不新增层次，沿用现有数据流：

```
UI 滑块
  → notifier.setMasterVolume(v)
  → MetronomeConfig.masterVolume
  → volumeFor(accent) = ratio × masterVolume
  → AudioEngine.playTick(volume: ...)
  → soundpool.setVolume(streamId, volume)   // 支持 >1.0
```

## Changes

### 1. `lib/models/metronome_config.dart`

- 删除 `strongVolume`、`weakVolume`、`subStrongVolume` 三个字段（其比例值 1.0/0.6/0.8 从未被用户修改，硬编码进 `volumeFor()` 即可）
- 新增 `masterVolume` 字段，默认 `1.5`，范围语义 `0.0–3.0`
- `volumeFor()` 改为：`ratio × masterVolume`，各拍比例固定为 strong:1.0 / weak:0.6 / subStrong:0.8 / silent:0.0

### 2. `lib/state/metronome_notifier.dart`

新增一个方法：

```dart
void setMasterVolume(double v) {
  final clamped = v.clamp(0.0, 3.0);
  state = state.copyWith(config: state.config.copyWith(masterVolume: clamped));
}
```

### 3. 设置 Sheet（`lib/ui/screens/metronome_screen.dart`）

在现有设置 sheet 的 vibrateEnabled 开关下方，插入音量滑块：

```
音量        150%
[━━━━━●──────────]
0%              300%
```

- `Slider(min: 0.0, max: 3.0, value: config.masterVolume)`
- 标签显示 `${(masterVolume * 100).round()}%`
- `onChanged` 调用 `notifier.setMasterVolume(v)`

## Error Handling

- `setMasterVolume()` 内部 clamp `[0.0, 3.0]`，UI 传入越界值安全无害

## Testing

在 `test/unit/metronome_config_test.dart`（新建）中验证：
- `volumeFor(strong)` 在 `masterVolume=1.5` 时返回 `1.5`
- `volumeFor(weak)` 在 `masterVolume=2.0` 时返回 `1.2`
- `volumeFor(silent)` 始终返回 `0.0`

## Out of Scope

- 各拍单独音量调节（现有三字段删除后如需恢复，可再加）
- 音频削波保护（soundpool 层面自行处理，300% 上限经验证可接受）
