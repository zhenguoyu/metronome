import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

/// 生成木鱼 / 木块风格的短促敲击声。
///
/// 目标：像“笃 / 哒”的木质敲击，而不是电子哔声。
/// 做法：
/// - 使用两三个较低的共振频率，模拟木腔体
/// - 很短的噪声瞬态模拟敲击起音
/// - 快速衰减，尾音略短
/// - 最后峰值归一化到接近满幅，保证手机外放尽量响
void writeWoodblock(String path, {
  required double bodyFreq,
  required double knockFreq,
  double durationSec = 0.045,
  double noiseLevel = 0.18,
  double brightness = 0.12,
}) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final raw = List<double>.filled(numSamples, 0.0);
  final rng = Random(path.hashCode);

  var maxAbs = 0.0;
  for (int i = 0; i < numSamples; i++) {
    final t = i / sampleRate;
    final progress = t / durationSec;

    // 木鱼感：主体快速衰减，但比纯 click 多一点“木腔”尾音。
    final bodyEnvelope = exp(-10.0 * progress);
    final knockEnvelope = exp(-26.0 * progress);

    final body =
        sin(2 * pi * bodyFreq * t) * 0.95 +
        sin(2 * pi * bodyFreq * 1.47 * t) * 0.35 +
        sin(2 * pi * bodyFreq * 2.18 * t) * brightness;

    // 更硬的一下“笃”的起音。
    final knock = sin(2 * pi * knockFreq * t) * knockEnvelope * 0.65;

    // 前 2.5ms 少量噪声，让声音像敲击木头，而不是纯音。
    final transient = (1.0 - t / 0.0025).clamp(0.0, 1.0);
    final noise = (rng.nextDouble() * 2.0 - 1.0) * transient * noiseLevel;

    final sample = body * bodyEnvelope + knock + noise;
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
  bytes.setUint8(0, 0x52); bytes.setUint8(1, 0x49); bytes.setUint8(2, 0x46); bytes.setUint8(3, 0x46);
  bytes.setUint32(4, 36 + numSamples * 2, Endian.little);
  bytes.setUint8(8, 0x57); bytes.setUint8(9, 0x41); bytes.setUint8(10, 0x56); bytes.setUint8(11, 0x45);
  bytes.setUint8(12, 0x66); bytes.setUint8(13, 0x6d); bytes.setUint8(14, 0x74); bytes.setUint8(15, 0x20);
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  bytes.setUint8(36, 0x64); bytes.setUint8(37, 0x61); bytes.setUint8(38, 0x74); bytes.setUint8(39, 0x61);
  bytes.setUint32(40, numSamples * 2, Endian.little);
  for (int i = 0; i < numSamples; i++) {
    bytes.setInt16(44 + i * 2, data[i], Endian.little);
  }
  File(path).writeAsBytesSync(bytes.buffer.asInt8List());
}

void main() {
  // 强拍：偏高一点的木鱼“笃”，清楚但不尖。
  writeWoodblock('assets/sounds/strong_tick.wav',
    bodyFreq: 760,
    knockFreq: 1350,
    durationSec: 0.050,
    noiseLevel: 0.20,
    brightness: 0.16,
  );

  // 弱拍：低一点、更厚的“哒”。
  writeWoodblock('assets/sounds/weak_tick.wav',
    bodyFreq: 520,
    knockFreq: 980,
    durationSec: 0.044,
    noiseLevel: 0.16,
    brightness: 0.09,
  );

  // 次强拍：介于强/弱之间。
  writeWoodblock('assets/sounds/sub_strong_tick.wav',
    bodyFreq: 640,
    knockFreq: 1160,
    durationSec: 0.047,
    noiseLevel: 0.18,
    brightness: 0.12,
  );

  print('Done: 3 woodblock click sounds generated in assets/sounds/');
}
