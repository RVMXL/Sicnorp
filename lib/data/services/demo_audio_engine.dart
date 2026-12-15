import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';

import '../../domain/entities/chaos_button.dart';
import '../../domain/entities/sicnorp_scenario.dart';
import '../../l10n/app_l10n.dart';
import 'effect_composer.dart';
import 'voice_fx.dart';

/// Плеер демо-аудио офлайн-режима.
///
/// Загружает WAV-ассеты (голос мок-актёра, реплики, стемы эффектов),
/// собирает эффекты чистым Dart-DSP через [EffectComposer] и играет их
/// через BytesSource (никаких временных файлов). Заодно держит TTS
/// для авто-суфлёра «Сталиозить».
///
/// Текущая локаль запоминается при каждом запуске (см. [currentLocale]):
/// её использует голос мок-актёра в активном «разговоре».
class DemoAudioEngine {
  DemoAudioEngine({EffectComposer? composer})
      : _composer = composer ?? EffectComposer() {
    _composer.sources = _emptySources();
  }

  final EffectComposer _composer;
  final AudioPlayer _player = AudioPlayer();
  final AudioPlayer _voicePlayer = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  bool _ttsConfigured = false;

  AppLocale currentLocale = AppLocale.en;

  final Map<String, WavPcm> _cache = {};

  /// Доступ к композитору (для «Живого теста микрофона»).
  EffectComposer get composer => _composer;

  // ------------------------------------------------------------ загрузка

  Future<WavPcm> _load(String assetPath) async {
    final cached = _cache[assetPath];
    if (cached != null) return cached;
    final bytes = await rootBundle.load(assetPath);
    final wav = WavPcm.decode(bytes.buffer.asUint8List())
        .resampleTo(kDemoSampleRate);
    _cache[assetPath] = wav;
    return wav;
  }

  static EffectSources _emptySources() {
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

  /// Загрузить все источники для локали (вызывается перед демо-клипом).
  Future<void> loadSources(AppLocale locale) async {
    currentLocale = locale;
    final lang = locale.name;
    _composer.sources = EffectSources(
      voice: await _load('assets/audio/$lang/voice_base.wav'),
      voicemailLine: await _load('assets/audio/$lang/voicemail_line.wav'),
      excuseLine: await _load('assets/audio/$lang/excuse_line.wav'),
      queueLine: await _load('assets/audio/$lang/queue_line.wav'),
      redirectLine: await _load('assets/audio/$lang/redirect_line.wav'),
      countdown: await _load('assets/audio/$lang/countdown.wav'),
      overLine: await _load('assets/audio/$lang/over_line.wav'),
      laugh: await _load('assets/audio/stems/laugh.wav'),
      applause: await _load('assets/audio/stems/applause.wav'),
      crickets: await _load('assets/audio/stems/crickets.wav'),
      drill: await _load('assets/audio/stems/drill.wav'),
      seagulls: await _load('assets/audio/stems/seagulls.wav'),
      siren: await _load('assets/audio/stems/siren.wav'),
      airport: await _load('assets/audio/stems/airport.wav'),
      elevator: await _load('assets/audio/stems/elevator.wav'),
      staticNoise: await _load('assets/audio/stems/static.wav'),
      beep: await _load('assets/audio/stems/beep.wav'),
      fanfare: await _load('assets/audio/stems/fanfare.wav'),
      simlish: await _load('assets/audio/stems/simlish.wav'),
      typing: await _load('assets/audio/stems/typing.wav'),
      whoosh: await _load('assets/audio/stems/whoosh.wav'),
      hangup: await _load('assets/audio/stems/hangup.wav'),
    );
  }

  // ------------------------------------------------------------ демо-клип

  /// Собрать и проиграть демо-клип кнопки. Возвращает длительность.
  Future<Duration> playEffect(
    AppLocale locale,
    ChaosAction action, {
    SicnorpScenario? forcedScenario,
  }) async {
    await loadSources(locale);
    final wav = _composer.compose(action, forcedScenario: forcedScenario);
    await _playClip(wav);
    return Duration(milliseconds: (wav.durationSeconds * 1000).round());
  }

  /// Проиграть уже собранный буфер (например, результат «Живого теста»).
  Future<void> playBuffer(WavPcm wav) => _playClip(wav);

  /// Голос мок-актёра в активном разговоре («Алло? Ты меня слышишь?...»).
  /// Вызывается MockCallService сразу после «Ответить» и раз в 8 секунд.
  Future<void> playCalleePhrase() async {
    final wav =
        await _load('assets/audio/${currentLocale.name}/voice_base.wav');
    await _voicePlayer.stop();
    await _voicePlayer.setReleaseMode(ReleaseMode.stop);
    await _voicePlayer.play(BytesSource(wav.toWav()));
  }

  Future<void> _playClip(WavPcm wav) async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.play(BytesSource(wav.toWav()));
  }

  Future<void> stop() async {
    await _player.stop();
    await _voicePlayer.stop();
    await _tts.stop();
  }

  /// Подписка на окончание воспроизведения (UI глушит волну и возвращает
  /// кнопку «Показать эффект»).
  StreamSubscription<void> listenComplete(void Function() onDone) =>
      _player.onPlayerComplete.listen((_) => onDone());

  // ------------------------------------------------------------ TTS

  /// Авто-суфлёр «Сталиозить»: безэмоциональный робот читает текст.
  Future<void> speakTyped(String text, AppLocale locale) async {
    currentLocale = locale;
    if (!_ttsConfigured) {
      await _tts.setLanguage(locale == AppLocale.ru ? 'ru-RU' : 'en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(0.7);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
      _ttsConfigured = true;
    }
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> dispose() async {
    await _player.dispose();
    await _voicePlayer.dispose();
    await _tts.stop();
  }
}
