import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

void writeWav(String path, double frequency, double durationSec, double amplitude) {
  const sampleRate = 44100;
  final numSamples = (sampleRate * durationSec).toInt();
  final data = Int16List(numSamples);

  for (int i = 0; i < numSamples; i++) {
    double t = i / sampleRate;
    double envelope = 1.0 - (t / durationSec).clamp(0.0, 1.0);
    data[i] = (amplitude * 32767 * envelope * sin(t * frequency * 2 * pi)).round();
  }

  final bytes = ByteData(44 + numSamples * 2);
  // RIFF header
  bytes.setUint8(0, 0x52); bytes.setUint8(1, 0x49); bytes.setUint8(2, 0x46); bytes.setUint8(3, 0x46);
  bytes.setUint32(4, 36 + numSamples * 2, Endian.little);
  bytes.setUint8(8, 0x57); bytes.setUint8(9, 0x41); bytes.setUint8(10, 0x56); bytes.setUint8(11, 0x45);
  // fmt chunk
  bytes.setUint8(12, 0x66); bytes.setUint8(13, 0x6d); bytes.setUint8(14, 0x74); bytes.setUint8(15, 0x20);
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  // data chunk
  bytes.setUint8(36, 0x64); bytes.setUint8(37, 0x61); bytes.setUint8(38, 0x74); bytes.setUint8(39, 0x61);
  bytes.setUint32(40, numSamples * 2, Endian.little);
  for (int i = 0; i < numSamples; i++) {
    bytes.setInt16(44 + i * 2, data[i], Endian.little);
  }
  File(path).writeAsBytesSync(bytes.buffer.asInt8List());
}

void main() {
  writeWav('assets/sounds/strong_tick.wav', 800, 0.10, 0.8);
  writeWav('assets/sounds/weak_tick.wav', 600, 0.06, 0.5);
  writeWav('assets/sounds/sub_strong_tick.wav', 700, 0.08, 0.65);
  print('Done: 3 WAV files generated in assets/sounds/');
}
