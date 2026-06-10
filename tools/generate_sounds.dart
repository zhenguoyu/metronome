import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// 生成传统节拍器风格的短促滴答声。
///
/// 目标：比最初版本更响，但保持“滴 / 答”的机械节拍器质感，避免刺耳尖叫。
/// 做法：
/// - 主音仍是干净的短正弦/少量二次谐波
/// - 很短的噪声瞬态模拟机械起音
/// - 峰值归一化到 16-bit 满幅，提升手机播放音量
/// - 不使用高阶谐波和强削波，避免“老鼠叫”
void writeClick(String path, {
  required double freq,
  double freqEnd = 0,
  double durationSec = 0.03,
  double noiseLevel = 0.10,
  double harmonic2 = 0.18,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final raw = List<double>.filled(numSamples, 0.0);
  final rng = Random(path.hashCode); // 确定性噪声

  var maxAbs = 0.0;
  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = t / durationSec;

    // 传统节拍器是很短的“敲击”，快速衰减但保留一点自然尾音。
    final envelope = exp(-8.5 * progress);

    final currentFreq = freqEnd > 0
        ? freq + (freqEnd - freq) * progress
        : freq;
    final phase = 2 * pi * currentFreq * t;

    final tone = sin(phase) + sin(phase * 2.0) * harmonic2;

    // 前 3ms 轻微噪声起音，让它像机械敲击，而不是纯哔声。
    final transient = (1.0 - t / 0.003).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() * 2.0 - 1.0) * transient * noiseLevel;

    final sample = (tone + noise) * envelope;
    raw[i] = sample;
    maxAbs = max(maxAbs, sample.abs());
  }

  final data = Int16List(numSamples);
  final gain = maxAbs == 0 ? 0.0 : 0.98 / maxAbs;
  for (int i = 0; i < numSamples; i++) {
    final sample = (raw[i] * gain).clamp(-0.98, 0.98);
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
  // 强拍“滴”：清脆但不尖叫。
  writeClick('assets/sounds/strong_tick.wav',
    freq: 1250,
    freqEnd: 950,
    durationSec: 0.032,
    noiseLevel: 0.12,
    harmonic2: 0.16,
  );

  // 弱拍“答”：更低、更木质。
  writeClick('assets/sounds/weak_tick.wav',
    freq: 760,
    freqEnd: 560,
    durationSec: 0.028,
    noiseLevel: 0.10,
    harmonic2: 0.12,
  );

  // 次强拍：介于两者之间。
  writeClick('assets/sounds/sub_strong_tick.wav',
    freq: 980,
    freqEnd: 760,
    durationSec: 0.030,
    noiseLevel: 0.11,
    harmonic2: 0.14,
  );

  print('Done: 3 traditional metronome click sounds generated in assets/sounds/');
}
