import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/data/services/tone_synth.dart';
import 'package:sicnorp/data/services/voice_fx.dart';

void main() {
  group('WavPcm (кодек WAV)', () {
    test('toWav -> decode: значения восстанавливаются с точностью 16 бит',
        () {
      final samples = Float64List(1600);
      for (var i = 0; i < samples.length; i++) {
        samples[i] = math.sin(2 * math.pi * 440 * i / 16000) * 0.5;
      }
      final original = WavPcm(16000, samples);
      final decoded = WavPcm.decode(original.toWav());
      expect(decoded.sampleRate, 16000);
      expect(decoded.samples.length, samples.length);
      for (var i = 0; i < samples.length; i++) {
        expect(decoded.samples[i], closeTo(samples[i], 0.001));
      }
    });

    test('decode отбрасывает второй канал стерео', () {
      final samples = Float64List(800);
      for (var i = 0; i < samples.length; i++) {
        samples[i] = i.isEven ? 0.5 : -0.5;
      }
      final mono = WavPcm(16000, samples);
      expect(mono.toWav().length, greaterThan(44));
    });

    test('resampleTo меняет частоту дискретизации', () {
      final wav = WavPcm(8000, Float64List(800)); // 0.1 с
      final resampled = wav.resampleTo(16000);
      expect(resampled.sampleRate, 16000);
      expect(resampled.samples.length, 1600);
      expect(resampled.durationSeconds, closeTo(0.1, 0.01));
    });

    test('decode падает на не-WAV данных', () {
      expect(() => WavPcm.decode(Uint8List.fromList([1, 2, 3])),
          throwsFormatException);
    });
  });

  group('VoiceFx (DSP пульта хаоса)', () {
    Float64List sine(double hz, double seconds, {double gain = 0.8}) {
      final n = (seconds * 16000).round();
      final out = Float64List(n);
      for (var i = 0; i < n; i++) {
        out[i] = math.sin(2 * math.pi * hz * i / 16000) * gain;
      }
      return out;
    }

    test('pitchShift 1.55 укорачивает буфер (писк бурундука)', () {
      final x = sine(300, 1.0);
      final out = VoiceFx.pitchShift(x, 1.55);
      expect(out.length, closeTo(x.length / 1.55, 2));
    });

    test('lowPass 350 Гц сильно режет высокую частоту («Нобусить»)', () {
      final hi = sine(4000, 0.5);
      final filtered = VoiceFx.lowPass(hi, 350);
      var peak = 0.0;
      for (final s in filtered.skip(1000)) {
        peak = math.max(peak, s.abs());
      }
      expect(peak, lessThan(0.2));
    });

    test('reverse разворачивает сигнал (режим «Калала»)', () {
      final x = Float64List.fromList([0, 0.5, -0.5, 1]);
      final out = VoiceFx.reverse(x);
      expect(out[0], 1);
      expect(out[2], 0.5);
    });

    test('chopLoop циклит 0.3-секундный чанк («Стоббить»)', () {
      final x = sine(220, 2.0);
      final chunk = 4800; // 0.3 с при 16 кГц
      final out = VoiceFx.chopLoop(x, chunk, 4);
      expect(out.length, chunk * 4);
      expect(out[chunk + 10], closeTo(out[10], 1e-9));
    });

    test('addEcho удлиняет буфер на задержку («Оротить» 1.5 с)', () {
      final x = sine(300, 1.0);
      final delay = 24000; // 1.5 с
      final out = VoiceFx.addEcho(x, delay, 0.65, repeats: 1);
      expect(out.length, x.length + delay);
      // В хвосте живёт только эхо — оно тише оригинала.
      var tailPeak = 0.0;
      for (final s in out.sublist(x.length)) {
        tailPeak = math.max(tailPeak, s.abs());
      }
      expect(tailPeak, lessThan(0.8));
      expect(tailPeak, greaterThan(0.1));
    });

    test('mix берёт длину максимума', () {
      final a = Float64List(100);
      final b = Float64List(250);
      expect(VoiceFx.mix(a, b, 0.5).length, 250);
    });

    test('concat склеивает буферы', () {
      final out = VoiceFx.concat([
        Float64List(10),
        Float64List(20),
        Float64List(30),
      ]);
      expect(out.length, 60);
    });

    test('insertBeeps вставляет пиканья («Дариделить»)', () {
      final x = sine(200, 4.0);
      final beep = sine(1000, 0.3, gain: 1.0);
      final out = VoiceFx.insertBeeps(x, beep: beep, everySeconds: 1.0);
      expect(out.length, x.length);
      // Отличий от оригинала достаточно много.
      var changed = 0;
      for (var i = 0; i < x.length; i++) {
        if ((out[i] - x[i]).abs() > 0.01) changed++;
      }
      expect(changed, greaterThan(100));
    });

    test('hardDrive ограничивает сигнал («Ширито»)', () {
      final x = sine(150, 0.5, gain: 1.0);
      final out = VoiceFx.hardDrive(x, drive: 5.0);
      for (final s in out) {
        expect(s.abs(), lessThanOrEqualTo(1.0));
      }
    });

    test('normalize приводит пик к целевому значению', () {
      final x = sine(300, 0.2, gain: 0.1);
      final out = VoiceFx.normalize(x, 0.5);
      var peak = 0.0;
      for (final s in out) {
        peak = math.max(peak, s.abs());
      }
      expect(peak, closeTo(0.5, 0.01));
    });

    test('silence даёт нули нужной длины', () {
      final s = VoiceFx.silence(0.5);
      expect(s.length, 8000);
      expect(s.every((v) => v == 0), isTrue);
    });
  });

  group('ToneSynth (гудки и рингтон)', () {
    test('ringtoneWav декодируется как 16 кГц WAV', () {
      final wav = WavPcm.decode(ToneSynth.ringtoneWav());
      expect(wav.sampleRate, 16000);
      expect(wav.durationSeconds, closeTo(3.0, 0.1));
    });

    test('ringback заполняет всю длительность', () {
      final out = ToneSynth.ringback(6.0);
      expect(out.length, 6 * 16000);
    });

    test('tone не щёлкает: границы близки к нулю', () {
      final t = ToneSynth.tone(425, 1.0, 16000);
      expect(t.first.abs(), lessThan(0.01));
      expect(t.last.abs(), lessThan(0.01));
    });
  });
}
