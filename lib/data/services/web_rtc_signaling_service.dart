import 'dart:async';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/app_config.dart';
import '../../domain/entities/call.dart';
import '../../domain/repositories/calls_repository.dart';

enum SicnorpSide { caller, callee }

/// Базовый обмен SDP/ICE между абонентами (ТЗ, раздел 4).
///
/// SDP передаётся через колонки `calls.offer_sdp` / `calls.answer_sdp`,
/// ICE-кандидаты — через таблицу `ice_candidates` с Supabase Realtime.
/// Экземпляр сервиса живёт ровно один звонок.
class WebRtcSignalingService {
  WebRtcSignalingService({
    required CallsRepository callsRepository,
    required String myId,
  })  : _calls = callsRepository,
        _myId = myId;

  final CallsRepository _calls;
  final String _myId;
  SicnorpSide? _side;

  RTCPeerConnection? _pc;
  MediaStream? _localStream;
  MediaStream? _remoteStream;
  String? _currentCallId;

  StreamSubscription<Call>? _callSub;
  StreamSubscription<Map<String, dynamic>>? _iceSub;

  final Set<String> _appliedCandidates = <String>{};

  final _callCtrl = StreamController<Call>.broadcast();
  final _remoteCtrl = StreamController<MediaStream>.broadcast();
  final _stateCtrl = StreamController<RTCPeerConnectionState>.broadcast();

  /// Обновления строки звонка (статус, redirect, excuse).
  Stream<Call> get callUpdates => _callCtrl.stream;

  /// Удалённый аудиопоток собеседника (после ответа).
  Stream<MediaStream> get remoteStreamEvents => _remoteCtrl.stream;

  /// Состояние WebRTC-соединения.
  Stream<RTCPeerConnectionState> get connectionState => _stateCtrl.stream;

  MediaStream? get remoteStream => _remoteStream;

  bool get isCaller => _side == SicnorpSide.caller;

  Map<String, dynamic> get _rtcConfig => {
        'iceServers': AppConfig.iceServers,
        'sdpSemantics': 'unified-plan',
      };

  // ------------------------------------------------------------------ public

  /// Звонящий: создаёт строку звонка с offer и ждёт answer.
  Future<Call> startAsCaller(String calleeId) async {
    _side = SicnorpSide.caller;
    final pc = await _createPeerConnection();
    final offer = await pc.createOffer(_offerConstraints);
    await pc.setLocalDescription(offer);
    final call = await _calls.placeCall(
      callerId: _myId,
      calleeId: calleeId,
      offerSdp: offer.sdp ?? '',
    );
    _currentCallId = call.id;
    _subscribe(call.id);
    return call;
  }

  /// Звонящий после сценария 5: дочерний звонок уже создан RPC,
  /// нужно приложить к нему offer и продолжить.
  Future<Call> adoptChildCall(Call child) async {
    _side = SicnorpSide.caller;
    final pc = await _createPeerConnection();
    final offer = await pc.createOffer(_offerConstraints);
    await pc.setLocalDescription(offer);
    final call = await _calls.attachOffer(child.id, offer.sdp ?? '');
    _currentCallId = call.id;
    _subscribe(call.id);
    return call;
  }

  /// Вызываемый: подписка на обновления и ICE, ожидание решения.
  ///
  /// [withMedia] = false — сценариям 1, 4 и 5: WebRTC-сессия не создаётся,
  /// микрофон не запрашивается. [rawAudio] — сценариям 2 и 3: отключаем
  /// эхоподавление и шумодав, иначе AEC вырезает инжектируемый звук
  /// (бульканье и голос секретаря) до того, как его услышит звонящий.
  Future<void> startAsCallee(
    String callId, {
    bool withMedia = true,
    bool rawAudio = false,
  }) async {
    _side = SicnorpSide.callee;
    _currentCallId = callId;
    if (withMedia) {
      await _createPeerConnection(rawAudio: rawAudio);
    }
    _subscribe(callId);
  }

  /// Принять звонок (обычный ответ).
  Future<void> accept() async {
    final pc = _pc;
    final callId = _currentCallId;
    if (pc == null || callId == null) return;
    final call = await _waitForOffer(callId);
    await pc.setRemoteDescription(
      RTCSessionDescription(call.offerSdp!, 'offer'),
    );
    final answer = await pc.createAnswer(_offerConstraints);
    await pc.setLocalDescription(answer);
    await _calls.submitAnswer(callId, answer.sdp ?? '');
  }

  /// Завершить/отклонить звонок с заданным статусом (в т.ч. sicnorp_*).
  Future<void> hangup(CallStatus status, {String? excuseText}) async {
    final callId = _currentCallId;
    await _teardown();
    if (callId != null) {
      await _calls.updateStatus(callId, status, excuseText: excuseText);
    }
  }

  /// Закрыть локальную сторону без изменения статуса строки звонка.
  /// Нужен сценарию 5: после RPC-перенаправления вызываемый просто выходит,
  /// не трогая статус родительского звонка.
  Future<void> leaveSilently() => _teardown();

  /// Переключить микрофон. Возвращает true, если после переключения он заглушён.
  Future<bool> toggleMute() async {
    final tracks = _localStream?.getAudioTracks() ?? const [];
    if (tracks.isEmpty) return false;
    final track = tracks.first;
    track.enabled = !track.enabled;
    return !track.enabled;
  }

  Future<void> dispose() async {
    await _teardown();
    await _callCtrl.close();
    await _remoteCtrl.close();
    await _stateCtrl.close();
  }

  // ----------------------------------------------------------------- private

  Map<String, dynamic> get _offerConstraints => {
        'offerToReceiveAudio': true,
        'offerToReceiveVideo': false,
      };

  /// Констрейнты микрофона. В «сыром» режиме AEC/NS/AGC выключены —
  /// динамик устройства доходит до микрофона без фильтрации
  /// (техническая база инжекта аудио в сценариях 2 и 3).
  Map<String, dynamic> _mediaConstraints({required bool rawAudio}) => rawAudio
      ? {
          'audio': {
            'echoCancellation': false,
            'noiseSuppression': false,
            'autoGainControl': false,
            'channelCount': 1,
          },
          'video': false,
        }
      : {'audio': true, 'video': false};

  /// Микрофон нужно запросить до getUserMedia: flutter_webrtc сам
  /// рантайм-пермиссию не запрашивает (Android 6+).
  Future<void> _ensureMicPermission() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted && !status.isLimited) {
      throw StateError('Нет доступа к микрофону');
    }
  }

  /// Offer прикладывается к строке звонка чуть позже события о звонке
  /// (например, в дочернем звонке сценария 5). Короткий опрос вместо гонки.
  Future<Call> _waitForOffer(String callId) async {
    for (var attempt = 0; attempt < 30; attempt++) {
      final call = await _calls.getCall(callId);
      if (call.offerSdp != null && call.offerSdp!.isNotEmpty) return call;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    throw StateError('Offer ещё не получен');
  }

  Future<RTCPeerConnection> _createPeerConnection({bool rawAudio = false}) async {
    await _ensureMicPermission();
    final pc = await createPeerConnection(_rtcConfig);
    final stream = await navigator.mediaDevices
        .getUserMedia(_mediaConstraints(rawAudio: rawAudio));
    _localStream = stream;
    for (final track in stream.getTracks()) {
      await pc.addTrack(track, stream);
    }
    pc.onIceCandidate = (candidate) {
      final callId = _currentCallId;
      if (callId == null || candidate.candidate == null) return;
      _calls.sendIceCandidate(
        callId: callId,
        senderId: _myId,
        candidate: {
          'candidate': candidate.candidate,
          'sdpMid': candidate.sdpMid,
          'sdpMLineIndex': candidate.sdpMLineIndex,
        },
      );
    };
    pc.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        _remoteStream = event.streams.first;
        _remoteCtrl.add(_remoteStream!);
      }
    };
    pc.onConnectionState = (state) => _stateCtrl.add(state);
    _pc = pc;
    return pc;
  }

  void _subscribe(String callId) {
    _callSub?.cancel();
    _iceSub?.cancel();
    _callSub = _calls.watchCall(callId).listen((call) {
      if (!_callCtrl.isClosed) _callCtrl.add(call);
    });
    _iceSub = _calls.watchIceCandidates(callId, _myId).listen(_applyCandidate);
    // Кандидаты могли прийти раньше подписки — добираем их из таблицы.
    _drainExistingIce(callId);
  }

  Future<void> _drainExistingIce(String callId) async {
    try {
      final candidates = await _calls.getIceCandidates(callId, _myId);
      for (final candidate in candidates) {
        await _applyCandidate(candidate);
      }
    } catch (_) {
      // Таблица ICE недоступна — продолжаем без запоздалых кандидатов.
    }
  }

  Future<void> _applyCandidate(Map<String, dynamic> candidate) async {
    final raw = candidate['candidate'] as String?;
    if (raw == null || raw.isEmpty) return;
    if (!_appliedCandidates.add(raw)) return;
    final pc = _pc;
    if (pc == null) return;
    try {
      await pc.addCandidate(RTCIceCandidate(
        raw,
        candidate['sdpMid'] as String?,
        (candidate['sdpMLineIndex'] as num?)?.toInt(),
      ));
    } catch (_) {
      // Запоздалый или невалидный кандидат не роняет звонок.
    }
  }

  Future<void> _teardown() async {
    await _callSub?.cancel();
    _callSub = null;
    await _iceSub?.cancel();
    _iceSub = null;
    _appliedCandidates.clear();
    try {
      await _localStream?.dispose();
    } catch (_) {
      // Повторная утилизация потока безопасна.
    }
    _localStream = null;
    _remoteStream = null;
    try {
      await _pc?.close();
    } catch (_) {
      // Соединение могло уже закрыться.
    }
    _pc = null;
    _currentCallId = null;
    _side = null;
  }
}
