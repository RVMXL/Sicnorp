import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'gurgle_synth.dart';

/// Инжект аудио в звонок — техническая база сценариев 2 и 3 (ТЗ, раздел 4).
///
/// v0.1.0 использует акустическую инжекцию: микрофонный трек остаётся
/// включённым, звуки воспроизводятся через динамик устройства, и собеседник
/// слышит их через микрофон. Это работает на любом устройстве без
/// нативного кода. Прямая подмена MediaStreamTrack (sender.replaceTrack)
/// из файла — в v0.2.
class SicnorpAudioInjector {
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  bool _ttsConfigured = false;

  /// Сценарий 2 «Шрёдингер»: зацикленное бульканье.
  Future<void> startGurgle() async {
    await _player.stop();
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.setVolume(1.0);
    await _player.play(BytesSource(GurgleSynth.wav()));
  }

  /// Сценарий 3 «Кринж-автоответчик»: голос секретаря (TTS устройства, ru-RU).
  Future<void> speakSecretary(String text) async {
    if (!_ttsConfigured) {
      await _tts.setLanguage('ru-RU');
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(0.8);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
      _ttsConfigured = true;
    }
    await _tts.speak(text);
  }

  Future<void> stopAll() async {
    await _player.stop();
    await _tts.stop();
  }

  Future<void> dispose() async {
    await _player.dispose();
    await _tts.stop();
  }
}
