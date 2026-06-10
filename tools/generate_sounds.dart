import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// 生成一个短促的打击音（像节拍器嘀嗒声）
///
/// [path] 输出路径
/// [freq] 基础频率(Hz)：嘀(高)=1200, 嗒(低)=800
/// [freqEnd] 终止频率(Hz)：频率滑降制造真实感，嘀保持尖锐，嗒稍微下沉
/// [durationSec] 总时长(秒)：~0.025s 短促清脆
/// [peakAmp] 峰值振幅 0.0-1.0
void writeClick(String path, {
  required double freq,
  double freqEnd = 0,
  double durationSec = 0.025,
  double peakAmp = 0.9,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);
  final rng = Random(path.hashCode); // 确定性噪声

  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = t / durationSec; // 0.0 → 1.0

    // 指数衰减包络 — 产生自然的打击音尾音
    // decayRate=8 意味着到持续时长结束时衰减到 exp(-8)≈0.03%
    const decayRate = 6.0;
    final envelope = exp(-decayRate * progress);

    // 频率滑降：从初始频率滑到终止频率
    final currentFreq = freqEnd > 0
        ? freq + (freqEnd - freq) * progress
        : freq;

    // 主音：正弦波
    final phase = 2 * pi * currentFreq * t;
    final tone = sin(phase);

    // 噪声瞬态：仅在开头的 10% 时段加入短促的"咔"声
    final noiseAmount = (1.0 - progress / 0.10).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() - 0.5) * 2.0 * noiseAmount * 0.15;

    final sample = (tone + noise) * envelope * peakAmp;
    data[i] = (sample * 32767).clamp(-32767, 32767).round();
  }

  final bytes = ByteData(44 + numSamples * 2);
  // RIFF header "RIFF"
  bytes.setUint8(0, 0x52); bytes.setUint8(1, 0x49); bytes.setUint8(2, 0x46); bytes.setUint8(3, 0x46);
  bytes.setUint32(4, 36 + numSamples * 2, Endian.little);
  // "WAVE"
  bytes.setUint8(8, 0x57); bytes.setUint8(9, 0x41); bytes.setUint8(10, 0x56); bytes.setUint8(11, 0x45);
  // fmt chunk "fmt "
  bytes.setUint8(12, 0x66); bytes.setUint8(13, 0x6d); bytes.setUint8(14, 0x74); bytes.setUint8(15, 0x20);
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);         // PCM
  bytes.setUint16(22, 1, Endian.little);         // mono
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);         // block align
  bytes.setUint16(34, 16, Endian.little);        // bits per sample
  // data chunk "data"
  bytes.setUint8(36, 0x64); bytes.setUint8(37, 0x61); bytes.setUint8(38, 0x74); bytes.setUint8(39, 0x61);
  bytes.setUint32(40, numSamples * 2, Endian.little);
  for (int i = 0; i < numSamples; i++) {
    bytes.setInt16(44 + i * 2, data[i], Endian.little);
  }
  File(path).writeAsBytesSync(bytes.buffer.asInt8List());
}

void main() {
  // 强拍"嘀" — 高而尖锐，频降小、保持清脆感
  writeClick('assets/sounds/strong_tick.wav',
    freq: 1200,
    freqEnd: 1000,
    durationSec: 0.025,
    peakAmp: 1.0,
  );

  // 弱拍"嗒" — 低而柔和
  writeClick('assets/sounds/weak_tick.wav',
    freq: 800,
    freqEnd: 600,
    durationSec: 0.025,
    peakAmp: 1.0,
  );

  // 次强拍 — 介于嘀嗒之间
  writeClick('assets/sounds/sub_strong_tick.wav',
    freq: 1000,
    freqEnd: 800,
    durationSec: 0.025,
    peakAmp: 1.0,
  );

  print('Done: 3 click sounds (嘀/嗒) generated in assets/sounds/');
}
