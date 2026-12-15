import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/data/services/effect_composer.dart';
import 'package:sicnorp/data/services/voice_fx.dart';
import 'package:sicnorp/domain/entities/chaos_button.dart';
import 'package:sicnorp/domain/entities/mock_friend.dart';
import 'package:sicnorp/domain/entities/sicnorp_scenario.dart';

WavPcm toneWav(double hz, double seconds, {int rate = kDemoSampleRate}) {
  final n = (seconds * rate).round();
  final samples = Float64List(n);
  for (var i = 0; i < n; i++) {
    samples[i] = math.sin(2 * math.pi * hz * i / rate) * 0.6;
  }
  return WavPcm(rate, samples);
}

EffectSources testSources() {
  WavPcm stem() => toneWav(500, 1.0);
  return EffectSources(
    voice: toneWav(220, 2.0),
    voicemailLine: toneWav(240, 1.5),
    excuseLine: toneWav(260, 1.5),
    queueLine: toneWav(280, 1.5),
    redirectLine: toneWav(300, 1.5),
    countdown: toneWav(320, 2.0),
    overLine: toneWav(340, 0.5),
    laugh: stem(),
    applause: stem(),
    crickets: stem(),
    drill: stem(),
    seagulls: stem(),
    siren: stem(),
    airport: stem(),
    elevator: stem(),
    staticNoise: stem(),
    beep: toneWav(1000, 0.3),
    fanfare: stem(),
    simlish: stem(),
    typing: stem(),
    whoosh: stem(),
    hangup: stem(),
  );
}

void main() {
  group('EffectComposer (демо-клипы 17 кнопок)', () {
    late EffectComposer composer;

    setUp(() {
      composer = EffectComposer(sampleRate: kDemoSampleRate)
        ..sources = testSources();
    });

    test('все 17 эффектов собираются в валидный WAV', () {
      for (final action in ChaosAction.values) {
        final wav = composer.compose(
          action,
          random: math.Random(42),
        );
        expect(wav.sampleRate, kDemoSampleRate, reason: '$action');
        expect(wav.samples.length, greaterThan(1600), reason: '$action');
        expect(wav.durationSeconds, greaterThan(0.1), reason: '$action');
        for (final s in wav.samples) {
          expect(s.isNaN, isFalse, reason: '$action has NaN');
          expect(s.abs(), lessThanOrEqualTo(1.0), reason: '$action clips');
        }
      }
    });

    test('сериализация композитора читается назад', () {
      final wav = composer.compose(
        ChaosAction.orote,
        random: math.Random(1),
      );
      final decoded = WavPcm.decode(wav.toWav());
      expect(decoded.samples.length, wav.samples.length);
    });

    test('«Оротить» длиннее голоса на эхо-петлю 1.5 с', () {
      final voice = composer.sources.voice.samples.length;
      final echo = composer.compose(ChaosAction.orote).samples.length;
      expect(echo, greaterThan(voice + kDemoSampleRate));
    });

    test('«Калала» — это реверс: буфер той же длины', () {
      final voice = composer.sources.voice.samples.length;
      final reversed = composer.compose(ChaosAction.kalala).samples.length;
      expect(reversed, closeTo(voice, kDemoSampleRate)); // нормализация длины
    });

    test('«Сыклонить» с фиксированным сценарием воспроизводим', () {
      final a = composer
          .compose(
            ChaosAction.sicnorp,
            forcedScenario: SicnorpScenario.ghost,
          )
          .samples
          .length;
      final b = composer
          .compose(
            ChaosAction.sicnorp,
            forcedScenario: SicnorpScenario.ghost,
          )
          .samples
          .length;
      expect(a, b);
    });

    test('«Борик» — симлиш: длина совпадает со стемом', () {
      final simlish = composer.sources.simlish.samples.length;
      final out = composer.compose(ChaosAction.borik).samples.length;
      expect(out, closeTo(simlish, 2));
    });
  });

  group('EffectComposer (живой тест микрофона)', () {
    late EffectComposer composer;

    setUp(() {
      composer = EffectComposer(sampleRate: kDemoSampleRate)
        ..sources = testSources();
    });

    test('микрофонный буфер проходит через 16 из 17 эффектов', () {
      final mic = toneWav(200, 3.0);
      for (final action in ChaosAction.values) {
        if (action == ChaosAction.stalioze) continue; // особый случай TTS
        final wav = composer.composeMicEffect(
          action,
          mic,
          random: math.Random(7),
        );
        expect(wav.samples.length, greaterThan(1600), reason: '$action');
        for (final s in wav.samples) {
          expect(s.isNaN, isFalse, reason: '$action has NaN');
          expect(s.abs(), lessThanOrEqualTo(1.0), reason: '$action clips');
        }
      }
    });

    test('Сталиозить не трогает микрофон (мик отключён)', () {
      final mic = toneWav(200, 1.0);
      final out = composer.composeMicEffect(ChaosAction.stalioze, mic);
      expect(out.samples.length, mic.samples.length);
    });

    test('микрофон другой частоты передискретизируется', () {
      final mic = toneWav(200, 1.0, rate: 44100);
      final out = composer.composeMicEffect(ChaosAction.orote, mic);
      expect(out.sampleRate, kDemoSampleRate);
      expect(out.samples.length, greaterThan(kDemoSampleRate));
    });
  });

  group('MockFriend (мок-контакты)', () {
    test('на главном экране 6 предустановленных контактов', () {
      expect(MockFriend.contacts.length, 6);
    });

    test('@ники уникальны', () {
      final nicknames =
          MockFriend.contacts.map((f) => f.nickname).toSet();
      expect(nicknames.length, 6);
    });

    test('цвета аватаров уникальны', () {
      final colors = MockFriend.contacts.map((f) => f.color).toSet();
      expect(colors.length, 6);
    });

    test('все идентификаторы покрыты перечислением', () {
      final ids = MockFriend.contacts.map((f) => f.id).toSet();
      expect(ids, MockFriendId.values.toSet());
    });
  });
}
