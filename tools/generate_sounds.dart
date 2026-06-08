import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// 生成一个高响度打击音
///
/// 核心技术：
///   - 软削波方波（丰富谐波）替代纯正弦波 → 感知响度 2-3x
///   - 三层频率叠加（高音咔嗒 + 中音体感 + 低音垫底）
///   - 两段式包络（快攻 → 平台保持 → 缓释）→ 最大化 RMS 能量
///   - 输出硬限幅 → 100% 峰值利用率
void writeClick(String path, {
  required double freq,
  double durationSec = 0.065,
  double peakAmp = 1.0,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);
  final rng = Random(path.hashCode);

  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = (t / durationSec).clamp(0.0, 1.0);

    // ── 两段式包络：最大化 RMS ──
    // 0-10% : 快攻 (0→1)
    // 10-50%: 平台保持 (1→0.8 缓降)
    // 50-100%: 释放 (指数衰减)
    final envelope = progress < 0.10
        ? progress / 0.10                           // 快攻
        : progress < 0.50
            ? 1.0 - 0.2 * ((progress - 0.10) / 0.40) // 平台缓降
            : (0.8 * exp(-4.0 * (progress - 0.50))); // 释放

    // ── 三层频率叠加 ──
    final phase = 2 * pi * t;

    // 层1: 高频咔嗒（主频 + 2倍频）
    final click = sin(phase * freq) * 0.55 +
                  sin(phase * freq * 2.0) * 0.25;

    // 层2: 中频体感（主频的 0.4x），仅前半段活跃
    final midFreq = freq * 0.4;
    final midEnv = (1.0 - progress / 0.50).clamp(0.0, 1.0);
    final mid = sin(phase * midFreq) * 0.35 * midEnv;

    // 层3: 低频敲击感（150-250Hz），快速衰减
    final lowFreq = 180 + (freq * 0.08);
    final lowEnv = exp(-12.0 * progress);
    final low = sin(phase * lowFreq) * 0.40 * lowEnv;

    // ── 软削波：丰富谐波，显著提升感知响度 ──
    final raw = click + mid + low;
    // 软削波 (tanh 替代): x/(1+|x|)，产生丰富谐波
    final x = raw * 2.5;
    final saturated = x / (1.0 + x.abs());

    // ── 噪声瞬态（开头 8% 时长）—— 模拟打击乐器起始 ──
    final noiseAmt = (1.0 - progress / 0.08).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() - 0.5) * 2.0 * noiseAmt * 0.20;

    final sample = (saturated + noise) * envelope * peakAmp;
    data[i] = (sample * 32767).clamp(-32767, 32767).round();
  }

  // ── 写入 WAV ──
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
  writeClick('assets/sounds/strong_tick.wav',
    freq: 1200, durationSec: 0.065, peakAmp: 1.0,
  );
  writeClick('assets/sounds/weak_tick.wav',
    freq: 800, durationSec: 0.065, peakAmp: 0.55,
  );
  writeClick('assets/sounds/sub_strong_tick.wav',
    freq: 1000, durationSec: 0.065, peakAmp: 0.75,
  );
  print('Done: high-volume clicks generated');
}
