import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

double softClip(double x) {
  final e = exp(2 * x);
  return (e - 1) / (e + 1);
}

/// 生成高响度短促打击音（电子节拍器 click）
///
/// 目标不是“干净正弦”，而是在手机扬声器上尽可能响、清楚、穿透：
/// - 多谐波叠加提升中高频能量
/// - 短噪声瞬态制造清晰起音
/// - tanh 饱和 + brick-wall 限幅提升 RMS 响度
/// - 所有非静默拍最终都顶到 16-bit PCM 满幅附近
void writeClick(String path, {
  required double freq,
  double freqEnd = 0,
  double durationSec = 0.035,
  double drive = 4.0,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);
  final rng = Random(path.hashCode); // 确定性噪声

  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = t / durationSec;

    // 前 12ms 保持很高能量，后面快速衰减。比纯指数衰减 RMS 更高。
    final hold = progress < 0.35 ? 1.0 : exp(-14.0 * (progress - 0.35));
    final clickEnvelope = hold.clamp(0.0, 1.0);

    final currentFreq = freqEnd > 0
        ? freq + (freqEnd - freq) * progress
        : freq;
    final phase = 2 * pi * currentFreq * t;

    // 多谐波：手机小喇叭对中高频更敏感，谐波能显著增加感知响度。
    final tone =
        sin(phase) * 1.00 +
        sin(phase * 2.0) * 0.55 +
        sin(phase * 3.0) * 0.32 +
        sin(phase * 5.0) * 0.18;

    // 起音噪声：前 4ms 的咔哒声，帮助在嘈杂环境中被听见。
    final transient = (1.0 - t / 0.004).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() * 2.0 - 1.0) * transient * 0.9;

    // 饱和失真 + 硬限幅：把峰值压住，同时提高平均能量（RMS）。
    final driven = (tone + noise) * clickEnvelope * drive;
    final saturated = softClip(driven);
    final sample = saturated.clamp(-1.0, 1.0);

    data[i] = (sample * 32767).round();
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
  // 强拍：高频、强 drive，最穿透。
  writeClick('assets/sounds/strong_tick.wav',
    freq: 1800,
    freqEnd: 1200,
    durationSec: 0.04,
    drive: 5.5,
  );

  // 弱拍：略低频，但同样满幅高 RMS，保证整体很响。
  writeClick('assets/sounds/weak_tick.wav',
    freq: 1100,
    freqEnd: 780,
    durationSec: 0.035,
    drive: 4.8,
  );

  // 次强拍：介于强/弱之间。
  writeClick('assets/sounds/sub_strong_tick.wav',
    freq: 1450,
    freqEnd: 1000,
    durationSec: 0.038,
    drive: 5.2,
  );

  print('Done: 3 loud clipped click sounds generated in assets/sounds/');
}
