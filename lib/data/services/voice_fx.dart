import 'dart:math' as math;
import 'dart:typed_data';

/// Частота дискретизации всего демо-аудио (ассеты и DSP).
const int kDemoSampleRate = 16000;

/// Моно PCM-буфер с заголовком WAV.
///
/// Все эффекты офлайн-демо (рулетка «Сыклонить», эхо-петля «Оротить»,
/// питч-шифт «Мандречить» и остальные кнопки пульта хаоса) собираются
/// чистым Dart-кодом из WAV-ассетов и WAV-буфера микрофона.
class WavPcm {
  WavPcm(this.sampleRate, this.samples)
      : assert(sampleRate > 0),
        assert(samples.isNotEmpty);

  final int sampleRate;

  /// Сэмплы в диапазоне -1..1.
  final Float64List samples;

  double get durationSeconds => samples.length / sampleRate;

  /// Сериализация: моно, 16 бит, PCM.
  Uint8List toWav() {
    final dataLength = samples.length * 2;
    final out = BytesBuilder();
    void le32(int v) => out.add(Uint8List.fromList(
        [v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255]));
    void le16(int v) =>
        out.add(Uint8List.fromList([v & 255, (v >> 8) & 255]));

    out.add('RIFF'.codeUnits);
    le32(36 + dataLength);
    out.add('WAVE'.codeUnits);
    out.add('fmt '.codeUnits);
    le32(16); // размер fmt-чанка
    le16(1); // PCM
    le16(1); // моно
    le32(sampleRate);
    le32(sampleRate * 2); // byte rate
    le16(2); // block align
    le16(16); // бит на сэмпл
    out.add('data'.codeUnits);
    le32(dataLength);

    final pcm = Int16List(samples.length);
    for (var i = 0; i < samples.length; i++) {
      pcm[i] = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    }
    out.add(pcm.buffer.asUint8List());
    return out.takeBytes();
  }

  /// Разбор WAV (PCM 8/16 бит, моно/стерео — берём первый канал).
  /// Формат ровно такой, каким его пишет tool/gen_demo_audio.py, поэтому
  /// парсер намеренно минимальный.
  static WavPcm decode(Uint8List bytes) {
    if (bytes.length < 44 ||
        String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' ||
        String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('Not a WAV file');
    }

    var offset = 12;
    int? audioFormat;
    int? channels;
    int? sampleRate;
    int? bitsPerSample;
    Uint8List? data;

    while (offset + 8 <= bytes.length) {
      final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final size = ByteData.sublistView(bytes, offset + 4, offset + 8)
          .getUint32(0, Endian.little);
      final body = offset + 8;
      if (id == 'fmt ' && body + 16 <= bytes.length) {
        final fmt = ByteData.sublistView(bytes, body, body + 16);
        audioFormat = fmt.getUint16(0, Endian.little);
        channels = fmt.getUint16(2, Endian.little);
        sampleRate = fmt.getUint32(4, Endian.little);
        bitsPerSample = fmt.getUint16(14, Endian.little);
      } else if (id == 'data') {
        final end = math.min(body + size, bytes.length);
        data = bytes.sublist(body, end);
      }
      offset = body + size + (size.isOdd ? 1 : 0);
    }

    if (audioFormat != 1 ||
        channels == null ||
        sampleRate == null ||
        bitsPerSample == null ||
        data == null ||
        data.isEmpty) {
      throw const FormatException('Unsupported WAV: PCM 8/16 bit expected');
    }

    final bytesPerSample = bitsPerSample ~/ 8;
    final frameCount = data.length ~/ (bytesPerSample * channels);
    final samples = Float64List(frameCount);
    for (var i = 0; i < frameCount; i++) {
      final base = i * bytesPerSample * channels;
      if (bitsPerSample == 16) {
        final v = ByteData.sublistView(data, base, base + 2)
            .getInt16(0, Endian.little);
        samples[i] = v / 32768.0;
      } else if (bitsPerSample == 8) {
        samples[i] = (data[base] - 128) / 128.0;
      } else {
        throw const FormatException('Unsupported bit depth');
      }
    }
    return WavPcm(sampleRate, samples);
  }

  /// Линейная передискретизация на новую частоту.
  WavPcm resampleTo(int targetRate) {
    if (targetRate == sampleRate) return this;
    final ratio = targetRate / sampleRate;
    final newLength = (samples.length * ratio).round();
    final out = Float64List(newLength);
    for (var i = 0; i < newLength; i++) {
      final src = i / ratio;
      final i0 = src.floor();
      final i1 = math.min(i0 + 1, samples.length - 1);
      final frac = src - i0;
      out[i] = samples[i0] * (1 - frac) + samples[i1] * frac;
    }
    return WavPcm(targetRate, out);
  }
}

/// DSP-операции для эффектов пульта хаоса.
abstract final class VoiceFx {
  /// Голос с изменённой высотой (классическая передискретизация:
  /// factor > 1 — выше и короче, factor < 1 — ниже и длиннее).
  static Float64List pitchShift(Float64List x, double factor) {
    final newLength = (x.length / factor).round();
    final out = Float64List(math.max(newLength, 1));
    for (var i = 0; i < out.length; i++) {
      final src = i * factor;
      final i0 = src.floor();
      final i1 = math.min(i0 + 1, x.length - 1);
      final frac = src - i0;
      out[i] = x[i0] * (1 - frac) + x[i1] * frac;
    }
    return out;
  }

  /// Однополюсный low-pass (режим «Нобусить» — под водой).
  static Float64List lowPass(Float64List x, double cutoffHz,
      {int sampleRate = kDemoSampleRate}) {
    final out = Float64List(x.length);
    final dt = 1.0 / sampleRate;
    final rc = 1.0 / (2 * math.pi * cutoffHz);
    final alpha = dt / (rc + dt);
    var acc = 0.0;
    for (var i = 0; i < x.length; i++) {
      acc += alpha * (x[i] - acc);
      out[i] = acc;
    }
    return out;
  }

  /// Однополюсный high-pass (рация «Раггрить»).
  static Float64List highPass(Float64List x, double cutoffHz,
      {int sampleRate = kDemoSampleRate}) {
    final lp = lowPass(x, cutoffHz, sampleRate: sampleRate);
    final out = Float64List(x.length);
    for (var i = 0; i < x.length; i++) {
      out[i] = x[i] - lp[i];
    }
    return out;
  }

  /// Реверс (режим «Калала»).
  static Float64List reverse(Float64List x) {
    final out = Float64List(x.length);
    for (var i = 0; i < x.length; i++) {
      out[i] = x[x.length - 1 - i];
    }
    return out;
  }

  /// «Матрица-лаг» «Стоббить»: первый чанк циклится заданное число раз.
  static Float64List chopLoop(Float64List x, int chunkSamples, int repeats) {
    final chunk = math.min(chunkSamples, x.length);
    final out = Float64List(chunk * repeats);
    for (var r = 0; r < repeats; r++) {
      for (var i = 0; i < chunk; i++) {
        out[r * chunk + i] = x[i];
      }
    }
    return out;
  }

  /// «Оротить»: эхо-петля — копия сигнала возвращается с задержкой.
  static Float64List addEcho(
    Float64List x,
    int delaySamples,
    double gain, {
    int repeats = 1,
  }) {
    final out = Float64List(x.length + delaySamples * repeats);
    for (var i = 0; i < x.length; i++) {
      out[i] += x[i];
    }
    for (var r = 1; r <= repeats; r++) {
      final shift = delaySamples * r;
      for (var i = 0; i < x.length; i++) {
        out[i + shift] += x[i] * gain * (1 / r);
      }
    }
    return out;
  }

  /// Микс двух буферов (длина — максимум, короткий добивается нулями).
  static Float64List mix(Float64List a, Float64List b, double gainB) {
    final out = Float64List(math.max(a.length, b.length));
    for (var i = 0; i < a.length; i++) {
      out[i] += a[i];
    }
    for (var i = 0; i < b.length; i++) {
      out[i] += b[i] * gainB;
    }
    return out;
  }

  /// Смена громкости.
  static Float64List gain(Float64List x, double g) {
    final out = Float64List(x.length);
    for (var i = 0; i < x.length; i++) {
      out[i] = x[i] * g;
    }
    return out;
  }

  /// Перемешивание сегментов со вставкой нулей (конкатенация).
  static Float64List concat(List<Float64List> parts) {
    final total = parts.fold<int>(0, (n, p) => n + p.length);
    final out = Float64List(total);
    var offset = 0;
    for (final p in parts) {
      out.setRange(offset, offset + p.length, p);
      offset += p.length;
    }
    return out;
  }

  /// Тишина заданной длительности.
  static Float64List silence(double seconds, {int sampleRate = kDemoSampleRate}) =>
      Float64List((seconds * sampleRate).round());

  /// Вставить пиканье цензуры («Дариделить») на случайные окна.
  static Float64List insertBeeps(
    Float64List x, {
    required Float64List beep,
    int sampleRate = kDemoSampleRate,
    double everySeconds = 1.0,
    double beepGain = 0.9,
    math.Random? random,
  }) {
    final rnd = random ?? math.Random();
    final out = Float64List.fromList(x);
    var at = (everySeconds * 0.7 * sampleRate).round();
    while (at + beep.length < out.length) {
      for (var i = 0; i < beep.length; i++) {
        out[at + i] = beep[i] * beepGain;
      }
      at += (everySeconds * sampleRate * (0.7 + rnd.nextDouble() * 0.6))
          .round();
    }
    return out;
  }

  /// Жёсткая компрессия + перегруз («Ширито»). Гиперболический тангенс
  /// вручную: в dart:math нет tanh.
  static Float64List hardDrive(Float64List x, {double drive = 4.0}) {
    final out = Float64List(x.length);
    for (var i = 0; i < x.length; i++) {
      final e = math.exp((x[i] * drive * 2).clamp(-40.0, 40.0));
      out[i] = (e - 1) / (e + 1);
    }
    return normalize(out, 0.95);
  }

  /// Ускорение с одновременным подъёмом тона («Логлоп», 1.5x).
  static Float64List speedUp(Float64List x, double factor) =>
      pitchShift(x, factor);

  /// Нормализация к целевому пику.
  static Float64List normalize(Float64List x, double peak) {
    var maxAbs = 0.0;
    for (var i = 0; i < x.length; i++) {
      final a = x[i].abs();
      if (a > maxAbs) maxAbs = a;
    }
    if (maxAbs == 0) return x;
    final g = peak / maxAbs;
    final out = Float64List(x.length);
    for (var i = 0; i < x.length; i++) {
      out[i] = x[i] * g;
    }
    return out;
  }

  /// Свести уровень громких мест (мягкий лимитер), чтобы склейки не
  /// щёлкали.
  static Float64List softLimit(Float64List x) {
    final out = Float64List(x.length);
    for (var i = 0; i < x.length; i++) {
      out[i] = x[i].clamp(-1.0, 1.0);
    }
    return out;
  }
}
