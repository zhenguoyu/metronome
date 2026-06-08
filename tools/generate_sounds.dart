import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// 生成清脆打击音 — 纯正弦 + 瞬态噪声 + 适度衰减
///
/// 设计目标：干脆利落但不过于短促，RMS 能量充足 = 响度最大化
void writeClick(String path, {
  required double freq,
  double durationSec = 0.030,
  double peakAmp = 1.0,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);
  final rng = Random(path.hashCode);

  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = t / durationSec;

    // 两段式包络：前 15% 保持峰值不衰减 → 最大化 RMS → 消除 setVolume 异步失效的影响
    final envelope = progress < 0.15
        ? 1.0                                          // 平台保持峰值
        : exp(-5.0 * (progress - 0.15));              // 之后指数衰减

    // 纯正弦波，干净无失真
    final phase = 2 * pi * freq * t;
    final tone = sin(phase);

    // 噪声瞬态 (前 8%) — 模拟打击"咔"声
    final noiseAmt = (1.0 - progress / 0.08).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() - 0.5) * 2.0 * noiseAmt * 0.22;

    final sample = (tone + noise) * envelope * peakAmp;
    data[i] = (sample * 32767).clamp(-32767, 32767).round();
  }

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
  // 强拍"嘀" — 高频穿透 + 满幅 + 峰值平台 → 最大响度
  writeClick('assets/sounds/strong_tick.wav',
    freq: 1400, peakAmp: 1.0,
  );
  // 弱拍"嗒" — 稍低频率 + 柔和音量
  writeClick('assets/sounds/weak_tick.wav',
    freq: 850, peakAmp: 0.50,
  );
  // 次强拍
  writeClick('assets/sounds/sub_strong_tick.wav',
    freq: 1100, peakAmp: 0.72,
  );
  print('Done: crisp, clean clicks at 100% amplitude');
}
