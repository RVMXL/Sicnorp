import 'dart:math' as math;
import 'dart:typed_data';

import '../../domain/entities/chaos_button.dart';
import '../../domain/entities/sicnorp_scenario.dart';
import 'gurgle_synth.dart';
import 'tone_synth.dart';
import 'voice_fx.dart';

/// Все исходные WAV, из которых композитор собирает эффекты.
class EffectSources {
  const EffectSources({
    required this.voice,
    required this.voicemailLine,
    required this.excuseLine,
    required this.queueLine,
    required this.redirectLine,
    required this.countdown,
    required this.overLine,
    required this.laugh,
    required this.applause,
    required this.crickets,
    required this.drill,
    required this.seagulls,
    required this.siren,
    required this.airport,
    required this.elevator,
    required this.staticNoise,
    required this.beep,
    required this.fanfare,
    required this.simlish,
    required this.typing,
    required this.whoosh,
    required this.hangup,
  });

  /// Тестовый голос мок-актёра («Алло? Ты меня слышишь?...»).
  final WavPcm voice;
  final WavPcm voicemailLine;
  final WavPcm excuseLine;
  final WavPcm queueLine;
  final WavPcm redirectLine;
  final WavPcm countdown;
  final WavPcm overLine;

  final WavPcm laugh;
  final WavPcm applause;
  final WavPcm crickets;
  final WavPcm drill;
  final WavPcm seagulls;
  final WavPcm siren;
  final WavPcm airport;
  final WavPcm elevator;
  final WavPcm staticNoise;
  final WavPcm beep;
  final WavPcm fanfare;
  final WavPcm simlish;
  final WavPcm typing;
  final WavPcm whoosh;
  final WavPcm hangup;
}

/// Композитор эффектов «Полного пульта хаоса».
///
/// Чистые функции над WAV-буферами: без ассетов и плееров — легко
/// тестируется. Этим же композитором обрабатывается живой микрофонный
/// буфер в «Живом тесте микрофона» (см. [composeMicEffect]).
class EffectComposer {
  EffectComposer({this.sampleRate = kDemoSampleRate});

  final int sampleRate;

  // -------------------------------------------------------- публичное

  /// Демо-клип кнопки: что услышит собеседник.
  WavPcm compose(
    ChaosAction action, {
    math.Random? random,
    SicnorpScenario? forcedScenario,
  }) {
    final rnd = random ?? math.Random();
    final samples = switch (action) {
      // Сыклонить — рулетка из 5 сценариев основного ТЗ.
      ChaosAction.sicnorp => _sicnorp(
          forcedScenario ?? SicnorpScenario.spin(random: rnd), rnd),
      ChaosAction.orote => _orote(),
      ChaosAction.hah => _hah(),
      ChaosAction.lazor => _lazor(rnd),
      ChaosAction.zanter => _zanter(),
      ChaosAction.stob => _stobBuffer(_at(sources.voice).samples),
      ChaosAction.mandrech => _mandrech(rnd),
      ChaosAction.loglop => VoiceFx.speedUp(_at(sources.voice).samples, 1.5),
      ChaosAction.nobuse => _underwater(_at(sources.voice).samples),
      ChaosAction.daridel => _beeped(_at(sources.voice).samples, rnd),
      ChaosAction.stalioze => VoiceFx.concat([
          _at(sources.typing).samples,
          _at(sources.voice).samples,
        ]),
      ChaosAction.ragger => _radio(_at(sources.voice).samples),
      ChaosAction.shirito => _whisperAmp(_at(sources.voice).samples),
      ChaosAction.tomrin => _tomrin(),
      ChaosAction.kalala => VoiceFx.reverse(_at(sources.voice).samples),
      ChaosAction.borik => _at(sources.simlish).samples,
      ChaosAction.pord => VoiceFx.concat([
          _at(sources.countdown).samples,
          _at(sources.fanfare).samples,
          _at(sources.hangup).samples,
        ]),
    };
    final limited = VoiceFx.softLimit(VoiceFx.normalize(samples, 0.85));
    return WavPcm(sampleRate, limited);
  }

  /// Эффект, применённый к живому буферу микрофона («Живой тест»).
  ///
  /// Сталиозить не поддерживается: его микрофон отключён, говорит только
  /// TTS-поле (UI показывает отдельный ввод).
  WavPcm composeMicEffect(
    ChaosAction action,
    WavPcm mic, {
    math.Random? random,
  }) {
    final rnd = random ?? math.Random();
    final m = mic.resampleTo(sampleRate);
    final samples = switch (action) {
      ChaosAction.sicnorp => _micRoulette(m.samples, rnd),
      ChaosAction.orote =>
        VoiceFx.addEcho(m.samples, (1.5 * sampleRate).round(), 0.65),
      ChaosAction.hah => _mixStem(m.samples, sources.laugh, 0.55, atSec: 1.0),
      ChaosAction.lazor => _mixStem(m.samples, _placeStem(rnd), 0.8, atSec: 0.3),
      ChaosAction.zanter => _micZanter(m.samples),
      ChaosAction.stob => _stobBuffer(m.samples),
      ChaosAction.mandrech => _mandrechSamples(m.samples, demon: rnd.nextBool()),
      ChaosAction.loglop => VoiceFx.speedUp(m.samples, 1.5),
      ChaosAction.nobuse => _underwater(m.samples),
      ChaosAction.daridel => _beeped(m.samples, rnd),
      ChaosAction.stalioze => m.samples, // особый случай, обрабатывается UI
      ChaosAction.ragger => _radio(m.samples),
      ChaosAction.shirito => _whisperAmp(m.samples),
      ChaosAction.tomrin => _mixStem(m.samples, sources.elevator, 0.7, atSec: 0.0),
      ChaosAction.kalala => VoiceFx.reverse(m.samples),
      ChaosAction.borik => _micBorik(m.samples),
      ChaosAction.pord => _micPord(m.samples),
    };
    final limited = VoiceFx.softLimit(VoiceFx.normalize(samples, 0.9));
    return WavPcm(sampleRate, limited);
  }

  // ---------------------------------------------------- Сыклонить

  Float64List _sicnorp(SicnorpScenario scenario, math.Random rnd) {
    final v = _at(sources.voice);
    switch (scenario) {
      case SicnorpScenario.ghost:
        // Бесконечный гудок: пара длинных гудков и тишина.
        return ToneSynth.ringback(6.0, sampleRate: sampleRate);
      case SicnorpScenario.schrodinger:
        // Бульканье (GurgleSynth) + помехи, в конце — фейковая ошибка.
        final gurgle = _loadGurgle();
        final beep = _at(sources.beep).samples;
        final mixed = VoiceFx.mix(
          VoiceFx.gain(gurgle.samples, 0.9),
          _at(sources.staticNoise).samples,
          0.25,
        );
        final out = Float64List(mixed.length);
        out.setRange(0, mixed.length, mixed);
        _place(out, beep, (mixed.length - beep.length) / sampleRate, 0.8);
        return out;
      case SicnorpScenario.voicemail:
        // Секретарь принимает звонок, в конце — сигнал.
        return VoiceFx.concat([
          _at(sources.voicemailLine).samples,
          VoiceFx.silence(0.3, sampleRate: sampleRate),
          _at(sources.beep).samples,
        ]);
      case SicnorpScenario.excuse:
        // Отбой + абсурдная отмазка звонящему.
        return VoiceFx.concat([
          _at(sources.hangup).samples,
          VoiceFx.silence(0.2, sampleRate: sampleRate),
          _at(sources.excuseLine).samples,
        ]);
      case SicnorpScenario.roulette:
        // Переброс: свист, автоинформатор, два голоса незнакомцев.
        final demonVoice = VoiceFx.pitchShift(v.samples, 0.72);
        return VoiceFx.concat([
          _at(sources.whoosh).samples,
          _at(sources.redirectLine).samples,
          VoiceFx.silence(0.2, sampleRate: sampleRate),
          VoiceFx.mix(v.samples, demonVoice, 0.9),
        ]);
    }
  }

  // ---------------------------------------------------- остальные

  Float64List _orote() => VoiceFx.addEcho(
        _at(sources.voice).samples,
        (1.5 * sampleRate).round(),
        0.65,
      );

  Float64List _hah() {
    final v = _at(sources.voice);
    final out = Float64List(v.samples.length + 3 * sampleRate);
    _place(out, v.samples, 0, 1.0);
    _place(out, _at(sources.laugh).samples, 1.2, 0.55);
    _place(out, _at(sources.applause).samples, v.durationSeconds + 0.3, 0.45);
    _place(
        out, _at(sources.crickets).samples, out.length / sampleRate - 2.8, 0.4);
    return out;
  }

  Float64List _lazor(math.Random rnd) => VoiceFx.mix(
        _at(sources.voice).samples,
        _at(_placeStem(rnd)).samples,
        0.75,
      );

  Float64List _zanter() {
    // Пранк-мост: гудки, затем два друга перебивают друг друга.
    final v = _at(sources.voice);
    final friendB = VoiceFx.pitchShift(v.samples, 0.68); // «второй друг»
    final turn = math.min(v.samples.length, 2 * sampleRate);
    return VoiceFx.concat([
      ToneSynth.ringback(1.2, sampleRate: sampleRate),
      VoiceFx.silence(0.15, sampleRate: sampleRate),
      Float64List.fromList(v.samples.sublist(0, turn)),
      VoiceFx.silence(0.1, sampleRate: sampleRate),
      Float64List.fromList(friendB.sublist(turn, math.min(turn * 2, friendB.length))),
      VoiceFx.silence(0.15, sampleRate: sampleRate),
      Float64List.fromList(v.samples.sublist(math.min(turn * 2, v.samples.length))),
      VoiceFx.silence(0.3, sampleRate: sampleRate),
      _at(sources.laugh).samples,
    ]);
  }

  Float64List _mandrech(math.Random rnd) =>
      _mandrechSamples(_at(sources.voice).samples, demon: rnd.nextBool());

  Float64List _tomrin() {
    // Лифтовая музыка петлится до длины автоинформатора + запас.
    final queue = _at(sources.queueLine);
    final music = _at(sources.elevator).samples;
    final targetLen = queue.samples.length + 2 * sampleRate;
    final out = Float64List(targetLen);
    for (var i = 0; i < targetLen; i++) {
      out[i] = music[i % music.length] * 0.9;
    }
    _place(out, queue.samples, 1.2, 1.0);
    return out;
  }

  // ---------------------------------------------------- микрофон

  Float64List _micRoulette(Float64List m, math.Random rnd) {
    const pool = [
      ChaosAction.orote,
      ChaosAction.stob,
      ChaosAction.daridel,
      ChaosAction.kalala,
      ChaosAction.mandrech,
      ChaosAction.nobuse,
      ChaosAction.loglop,
    ];
    final picked = pool[rnd.nextInt(pool.length)];
    return composeMicEffect(picked, WavPcm(sampleRate, m), random: rnd).samples;
  }

  Float64List _micZanter(Float64List m) {
    final demon = VoiceFx.pitchShift(m, 0.7);
    return VoiceFx.concat([
      ToneSynth.ringback(1.2, sampleRate: sampleRate),
      VoiceFx.silence(0.1, sampleRate: sampleRate),
      m,
      VoiceFx.silence(0.2, sampleRate: sampleRate),
      demon,
    ]);
  }

  Float64List _micBorik(Float64List m) {
    // Симлиш перебивает записанный голос.
    final simlish = _at(sources.simlish).samples;
    final simlishCut = math.min(simlish.length, 2 * sampleRate);
    final micCut = math.min(m.length, (2.2 * sampleRate).round());
    return VoiceFx.concat([
      Float64List.fromList(simlish.sublist(0, simlishCut)),
      VoiceFx.silence(0.2, sampleRate: sampleRate),
      Float64List.fromList(m.sublist(micCut)),
    ]);
  }

  Float64List _micPord(Float64List m) {
    final countdown = _at(sources.countdown);
    final head = math.min(m.length, countdown.samples.length);
    final ducked = Float64List.fromList(m.sublist(0, head));
    for (var i = 0; i < head; i++) {
      ducked[i] *= 0.25; // голос чуть приглушён под отсчётом
    }
    return VoiceFx.concat([
      VoiceFx.mix(
        countdown.samples.sublist(0, head),
        ducked,
        0.5,
      ),
      Float64List.fromList(countdown.samples.sublist(head)),
      _at(sources.fanfare).samples,
      _at(sources.hangup).samples,
    ]);
  }

  // ---------------------------------------------------- helpers

  Float64List _mandrechSamples(Float64List x, {required bool demon}) {
    if (demon) {
      return VoiceFx.lowPass(
        VoiceFx.pitchShift(x, 0.62),
        900,
        sampleRate: sampleRate,
      );
    }
    return VoiceFx.pitchShift(x, 1.55);
  }

  Float64List _stobBuffer(Float64List x) {
    final chunk = (0.3 * sampleRate).round();
    final looped = VoiceFx.chopLoop(x, chunk, 4);
    return VoiceFx.concat([
      looped,
      VoiceFx.silence(0.25, sampleRate: sampleRate),
      looped,
    ]);
  }

  Float64List _underwater(Float64List x) =>
      VoiceFx.normalize(
        VoiceFx.lowPass(x, 350, sampleRate: sampleRate),
        0.9,
      );

  Float64List _beeped(Float64List x, math.Random rnd) => VoiceFx.insertBeeps(
        x,
        beep: _at(sources.beep).samples,
        sampleRate: sampleRate,
        everySeconds: 0.9 + rnd.nextDouble() * 0.4,
        random: rnd,
      );

  Float64List _radio(Float64List x) {
    // Полоса рации + пакеты помех + «приём» в конце.
    final band = VoiceFx.highPass(
      VoiceFx.lowPass(x, 2800, sampleRate: sampleRate),
      320,
      sampleRate: sampleRate,
    );
    final withStatic = VoiceFx.mix(band, _at(sources.staticNoise).samples, 0.35);
    final over = _at(sources.overLine);
    final out = Float64List(withStatic.length + over.samples.length);
    out.setRange(0, withStatic.length, withStatic);
    final overAt = out.length - over.samples.length;
    _place(out, over.samples, overAt / sampleRate, 1.0);
    return VoiceFx.softLimit(out);
  }

  Float64List _whisperAmp(Float64List x) {
    final driven = VoiceFx.hardDrive(x, drive: 5.0);
    final bass = VoiceFx.lowPass(driven, 500, sampleRate: sampleRate);
    return VoiceFx.normalize(VoiceFx.mix(driven, bass, 0.35), 0.98);
  }

  WavPcm _placeStem(math.Random rnd) {
    final places = [
      sources.drill,
      sources.seagulls,
      sources.siren,
      sources.airport,
    ];
    return places[rnd.nextInt(places.length)];
  }

  Float64List _mixStem(
    Float64List base,
    WavPcm stem,
    double gain, {
    required double atSec,
  }) {
    final out = Float64List.fromList(base);
    _place(out, _at(stem).samples, atSec, gain);
    return out;
  }

  static void _place(Float64List out, Float64List piece, double atSec,
      double gain) {
    final at = (atSec * kDemoSampleRate).round();
    final end = math.min(at + piece.length, out.length);
    for (var i = math.max(at, 0); i < end; i++) {
      out[i] += piece[i - at] * gain;
    }
  }

  WavPcm _at(WavPcm w) =>
      w.sampleRate == sampleRate ? w : w.resampleTo(sampleRate);

  WavPcm _loadGurgle() {
    // Бульканье «Шрёдингера» синтезируется на лету (8 бит, 8 кГц) —
    // почти как в телефоне 90-х.
    final wav = GurgleSynth.wav(seconds: 3);
    return WavPcm.decode(wav).resampleTo(sampleRate);
  }

  /// Источники подставляются снаружи (ассеты или тестовые заглушки).
  EffectSources sources = _defaultSources();

  static EffectSources _defaultSources() {
    WavPcm stub() => WavPcm(kDemoSampleRate, Float64List(1));
    return EffectSources(
      voice: stub(),
      voicemailLine: stub(),
      excuseLine: stub(),
      queueLine: stub(),
      redirectLine: stub(),
      countdown: stub(),
      overLine: stub(),
      laugh: stub(),
      applause: stub(),
      crickets: stub(),
      drill: stub(),
      seagulls: stub(),
      siren: stub(),
      airport: stub(),
      elevator: stub(),
      staticNoise: stub(),
      beep: stub(),
      fanfare: stub(),
      simlish: stub(),
      typing: stub(),
      whoosh: stub(),
      hangup: stub(),
    );
  }
}
