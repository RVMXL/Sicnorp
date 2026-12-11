import 'dart:math';

import '../../../core/app_config.dart';
import '../../../data/services/excuse_service.dart';
import '../../../data/services/sicnorp_audio_injector.dart';
import '../../../data/services/web_rtc_signaling_service.dart';
import '../../../domain/entities/call.dart';
import '../../../domain/entities/sicnorp_scenario.dart';
import '../../../domain/repositories/calls_repository.dart';
import '../../../data/content/sicnorp_content.dart';

/// Исполнение выпавшего сценария «Сыклонить» на входящем звонке
/// (ТЗ, раздел 7).
class SicnorpScenarioRunner {
  SicnorpScenarioRunner({
    required WebRtcSignalingService signaling,
    required SicnorpAudioInjector injector,
    required CallsRepository calls,
    required ExcuseService excuses,
  })  : _signaling = signaling,
        _injector = injector,
        _calls = calls,
        _excuses = excuses;

  final WebRtcSignalingService _signaling;
  final SicnorpAudioInjector _injector;
  final CallsRepository _calls;
  final ExcuseService _excuses;

  /// Возвращает краткое описание результата для UI вызываемого.
  Future<String> run(SicnorpScenario scenario, Call call) async {
    switch (scenario) {
      case SicnorpScenario.ghost:
        // Сценарий 1: без WebRTC-сессии (микрофон не нужен), статус
        // sicnorp_ghost — звонящий видит обычные гудки.
        await _signaling.startAsCallee(call.id, withMedia: false);
        await _signaling.hangup(CallStatus.sicnorpGhost);
        return 'Гудки навсегда. Звонящий ещё ничего не понял.';

      case SicnorpScenario.schrodinger:
        // Сценарий 2: ответ с «сырым» звуком, бульканье, через 3 секунды —
        // фейковая ошибка.
        await _signaling.startAsCallee(call.id, rawAudio: true);
        await _signaling.accept();
        await _injector.startGurgle();
        await Future<void>.delayed(AppConfig.schrodingerDuration);
        await _injector.stopAll();
        await _signaling.hangup(CallStatus.sicnorpSchrodinger);
        return 'Связь оборвана. Звонящий винит оператора.';

      case SicnorpScenario.voicemail:
        // Сценарий 3: голосовой секретарь принимает звонок и вешает трубку.
        // Тоже «сырой» звук — иначе AEC съест голос секретаря.
        await _signaling.startAsCallee(call.id, rawAudio: true);
        await _signaling.accept();
        final lines = kSecretaryLines;
        final line = lines[Random().nextInt(lines.length)];
        await _injector.speakSecretary(line);
        await _injector.stopAll();
        await _signaling.hangup(CallStatus.sicnorpVoicemail);
        return 'Секретарь отработал и завершил звонок.';

      case SicnorpScenario.excuse:
        // Сценарий 4: отказ + абсурдная отмазка звонящему. Без медиа.
        await _signaling.startAsCallee(call.id, withMedia: false);
        final excuse = await _excuses.randomExcuse();
        await _signaling.hangup(CallStatus.sicnorpExcuse, excuseText: excuse);
        return 'Отмазка доставлена: $excuse';

      case SicnorpScenario.roulette:
        // Сценарий 5: атомарное перенаправление случайному онлайн-пользователю
        // из пула roulette_pool. Вызываемый из WebRTC просто выходит.
        await _signaling.startAsCallee(call.id, withMedia: false);
        final newCallId = await _calls.redirectToRandomUser(call.id);
        await _signaling.leaveSilently();
        return newCallId == null
            ? 'В пуле рулетки никого. Звонок закрыт.'
            : 'Звонок улетел случайному незнакомцу.';
    }
  }
}
