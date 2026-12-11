import 'dart:math';
import 'dart:typed_data';

/// Синтезатор «бульканья» для сценария 2 «Шрёдингер» (ТЗ, раздел 7).
///
/// WAV собирается в памяти без ассетов: 8 kHz, моно, 8-bit —
/// телефонное качество здесь только в плюс атмосфере.
class GurgleSynth {
  const GurgleSynth._();

  static Uint8List wav({int seconds = 2, int sampleRate = 8000}) {
    final rnd = Random();
    final samples = <int>[];
    var t = 0.0;

    while (t < seconds) {
      // Один «пузырь»: чирп с плавной огибающей и лёгким шумом воды.
      final bubbleLength = 0.08 + rnd.nextDouble() * 0.12;
      final startFreq = 90.0 + rnd.nextDouble() * 160.0;
      final endFreq = startFreq * (1.4 + rnd.nextDouble() * 0.8);
      final phase = rnd.nextDouble() * 2 * pi;
      final n = (bubbleLength * sampleRate).round();

      for (var i = 0; i < n; i++) {
        final p = i / n;
        final freqNow = startFreq + (endFreq - startFreq) * p;
        final envelope = sin(pi * p);
        final value = sin(phase + 2 * pi * freqNow * i / sampleRate) * envelope;
        final noise = (rnd.nextDouble() - 0.5) * 0.2;
        samples.add(((value + noise) * 127).round() + 128);
        t += 1.0 / sampleRate;
      }

      // Пауза между пузырями.
      final gap = (rnd.nextDouble() * 0.06 * sampleRate).round();
      for (var i = 0; i < gap; i++) {
        samples.add(128);
        t += 1.0 / sampleRate;
      }
    }

    final data = BytesBuilder();
    for (final s in samples) {
      data.addByte(s.clamp(0, 255).toInt());
    }

    final out = BytesBuilder();
    out.add(_wavHeader(samples.length, sampleRate));
    out.add(data.takeBytes());
    return out.takeBytes();
  }

  /// Заголовок WAV для PCM: моно, 8 бит.
  static List<int> _wavHeader(int dataLength, int sampleRate) {
    List<int> le32(int v) =>
        [v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255];
    List<int> le16(int v) => [v & 255, (v >> 8) & 255];

    return <int>[
      ...'RIFF'.codeUnits,
      ...le32(36 + dataLength),
      ...'WAVE'.codeUnits,
      ...'fmt '.codeUnits,
      ...le32(16), // размер fmt-чанка
      ...le16(1), // PCM
      ...le16(1), // моно
      ...le32(sampleRate),
      ...le32(sampleRate), // byte rate = sr * 1 байт * 1 канал
      ...le16(1), // block align
      ...le16(8), // бит на сэмпл
      ...'data'.codeUnits,
      ...le32(dataLength),
    ];
  }
}
