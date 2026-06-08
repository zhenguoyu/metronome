import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// 生成高响度打击音
///
/// 原理：
///   1. 3ms 宽带噪声瞬态 → 模拟打击"啪"声起始
///   2. 纯正弦体音（保持清脆）→ 不是闷糊的低频
///   3. 硬限幅（peakAmp>1.0 的过载削波）→ 波形被压成近方波，RMS 能
///      量比纯正弦高 40%+，主观响度翻倍
///   4. 最终归一化到满幅（32767）→ 100% 数字动态范围利用
void writeClick(String path, {
  required double freq,
  double durationSec = 0.028,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);
  final rng = Random(path.hashCode);

  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = (t / durationSec).clamp(0.0, 1.0);

    // ── 包络：瞬发 → 快速衰减 ──
    final envelope = progress < 0.08
        ? progress / 0.08                               // 0-2.2ms: 急攻
        : exp(-6.0 * (progress - 0.08));                 // 之后指数衰减

    // ── 宽带噪声瞬态（前 3ms）─ 模拟打击敲击起始 ──
    final noiseWindow = (1.0 - progress / 0.10).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() - 0.5) * 2.0 * noiseWindow * 0.35;

    // ── 纯正弦体音 ──
    final phase = 2 * pi * freq * t;
    final tone = sin(phase);

    // ── 组合 → 过载削波 → 压成近方波 → 最大化 RMS ──
    final raw = (tone * 0.65 + noise) * envelope;
    final driven = raw * 3.0;              // +9.5dB 过载推子
    final clipped = driven.clamp(-1.0, 1.0); // 硬限幅 → 丰富的奇次谐波

    data[i] = (clipped * 32767).round();
  }

  // WAV 写入（与之前相同）
  final bytes = ByteData(44 + numSamples * 2);
  bytes.setUint8(0, 0x52); bytes.setUint8(1, 0x49);
  bytes.setUint8(2, 0x46); bytes.setUint8(3, 0x46);
  bytes.setUint32(4, 36 + numSamples * 2, Endian.little);
  bytes.setUint8(8, 0x57); bytes.setUint8(9, 0x41);
  bytes.setUint8(10, 0x56); bytes.setUint8(11, 0x45);
  bytes.setUint8(12, 0x66); bytes.setUint8(13, 0x6d);
  bytes.setUint8(14, 0x74); bytes.setUint8(15, 0x20);
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  bytes.setUint8(36, 0x64); bytes.setUint8(37, 0x61);
  bytes.setUint8(38, 0x74); bytes.setUint8(39, 0x61);
  bytes.setUint32(40, numSamples * 2, Endian.little);
  for (int i = 0; i < numSamples; i++) {
    bytes.setInt16(44 + i * 2, data[i], Endian.little);
  }
  File(path).writeAsBytesSync(bytes.buffer.asInt8List());
}

void main() {
  // 强拍 — 饱和谐波、极响
  writeClick('assets/sounds/strong_tick.wav', freq: 1600);
  // 弱拍 — 同样过载削波，频率稍低做区分
  writeClick('assets/sounds/weak_tick.wav', freq: 900);
  // 次强拍
  writeClick('assets/sounds/sub_strong_tick.wav', freq: 1250);
  print('Done: hard-limited loud clicks (brick-wall mastered)');
}
