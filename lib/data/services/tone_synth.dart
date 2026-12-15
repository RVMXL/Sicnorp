import 'dart:math' as math;
import 'dart:typed_data';

import 'voice_fx.dart';

/// Синтез простых тонов (рингтон, гудки) — без ассетов, как GurgleSynth
/// в сценариях «Шрёдингер».
abstract final class ToneSynth {
  /// Классический русский рингтон: 425 Гц — 0.8 с, пауза 0.2 с, 0.8 с,
  /// пауза 1.2 с (цикл 3 с). Отдаётся как WAV для зацикливания.
  static Uint8List ringtoneWav({int sampleRate = kDemoSampleRate}) {
    final on1 = tone(425, 0.8, sampleRate);
    final gap1 = VoiceFx.silence(0.2, sampleRate: sampleRate);
    final on2 = tone(425, 0.8, sampleRate);
    final gap2 = VoiceFx.silence(1.2, sampleRate: sampleRate);
    return WavPcm(
      sampleRate,
      VoiceFx.softLimit(
          VoiceFx.normalize(VoiceFx.concat([on1, gap1, on2, gap2]), 0.7)),
    ).toWav();
  }

  /// Гудок вызова («Сыклонить» — бесконечный гудок): 1 с тон / 4 с пауза.
  static Float64List ringback(double seconds,
      {int sampleRate = kDemoSampleRate}) {
    final parts = <Float64List>[];
    var left = seconds;
    while (left > 0) {
      final on = tone(425, math.min(1.0, left), sampleRate);
      parts.add(on);
      left -= 1.0;
      if (left > 0) {
        final gapLen = math.min(4.0, left);
        parts.add(VoiceFx.silence(gapLen, sampleRate: sampleRate));
        left -= gapLen;
      }
    }
    return VoiceFx.softLimit(VoiceFx.normalize(VoiceFx.concat(parts), 0.6));
  }

  /// Занято: частые короткие гудки.
  static Float64List busy(double seconds, {int sampleRate = kDemoSampleRate}) {
    final parts = <Float64List>[];
    var left = seconds;
    while (left > 0) {
      final on = math.min(0.35, left);
      parts.add(tone(425, on, sampleRate, gain: 0.6));
      left -= on;
      final gap = math.min(0.35, left);
      if (gap > 0) {
        parts.add(VoiceFx.silence(gap, sampleRate: sampleRate));
        left -= gap;
      }
    }
    return VoiceFx.concat(parts);
  }

  /// Чистый тон с мягкой огибающей (без щелчков на границах).
  static Float64List tone(
    double hz,
    double seconds,
    int sampleRate, {
    double gain = 1.0,
  }) {
    final n = (seconds * sampleRate).round();
    final out = Float64List(n);
    for (var i = 0; i < n; i++) {
      final t = i / sampleRate;
      final fade = seconds > 0.04 ? 0.02 : 0.0;
      var env = 1.0;
      if (t < fade) env = t / fade;
      final tail = seconds - t;
      if (fade > 0 && tail < fade) env = math.min(env, tail / fade);
      out[i] = math.sin(2 * math.pi * hz * t) * env * gain;
    }
    return out;
  }
}
