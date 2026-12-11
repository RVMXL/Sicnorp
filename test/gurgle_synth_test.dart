import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/data/services/gurgle_synth.dart';

void main() {
  group('GurgleSynth (сценарий 2 «Шрёдингер»)', () {
    test('WAV собирается корректным заголовком RIFF/WAVE', () {
      final wav = GurgleSynth.wav(seconds: 1);
      final riff = String.fromCharCodes(wav.sublist(0, 4));
      final wave = String.fromCharCodes(wav.sublist(8, 12));
      final data = String.fromCharCodes(wav.sublist(36, 40));

      expect(riff, 'RIFF');
      expect(wave, 'WAVE');
      expect(data, 'data');
    });

    test('данных хватает минимум на секунду 8 kHz', () {
      final wav = GurgleSynth.wav(seconds: 1);
      // 44 байта заголовка + 8000 сэмплов по 1 байту.
      expect(wav.lengthInBytes, greaterThan(44 + 8000));
    });

    test('сэмплы лежат в диапазоне 8-bit (0..255)', () {
      final wav = Uint8List.fromList(GurgleSynth.wav(seconds: 2));
      final samples = wav.sublist(44);
      final maxSample = samples.reduce(max);
      final minSample = samples.reduce(min);
      expect(maxSample, lessThanOrEqualTo(255));
      expect(minSample, greaterThanOrEqualTo(0));
      // Не чистая тишина: звук реально «булькает».
      expect(maxSample - minSample, greaterThan(60));
    });
  });
}

int max(int a, int b) => a > b ? a : b;
int min(int a, int b) => a < b ? a : b;
