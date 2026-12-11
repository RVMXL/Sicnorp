import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/services/excuse_service.dart';
import '../../../data/services/sicnorp_audio_injector.dart';
import '../../../data/services/web_rtc_signaling_service.dart';
import '../../../domain/entities/call.dart';
import '../../../domain/entities/profile.dart';
import '../../../domain/entities/sicnorp_scenario.dart';
import '../../../domain/repositories/calls_repository.dart';
import '../../../domain/repositories/friends_repository.dart';
import '../../sicnorp/scenario_runner.dart';

// ------------------------------------------------------------------ events

sealed class CallEvent {
  const CallEvent();
}

class CallOutgoingRequested extends CallEvent {
  const CallOutgoingRequested(this.target);

  final Profile target;
}

class CallIncomingReceived extends CallEvent {
  const CallIncomingReceived(this.call);

  final Call call;
}

class CallAccepted extends CallEvent {
  const CallAccepted();
}

class CallDeclined extends CallEvent {
  const CallDeclined();
}

/// Выпал сценарий на рулетке «Сыклонить».
class CallSicnorpChosen extends CallEvent {
  const CallSicnorpChosen(this.scenario);

  final SicnorpScenario scenario;
}

class CallHangupRequested extends CallEvent {
  const CallHangupRequested();
}

class CallMuteToggled extends CallEvent {
  const CallMuteToggled();
}

/// Пользователь закрыл экран завершённого звонка.
class CallReset extends CallEvent {
  const CallReset();
}

class _CallRowUpdated extends CallEvent {
  const _CallRowUpdated(this.call);

  final Call call;
}

class _ChildCallArrived extends CallEvent {
  const _ChildCallArrived(this.call);

  final Call call;
}

// ------------------------------------------------------------------ states

sealed class CallState {
  const CallState();

  Call? get callOrNull => null;
}

class CallIdle extends CallState {
  const CallIdle();
}

/// Звонящий ждёт ответа. Статус sicnorp_ghost (сценарий 1) выглядит
/// для звонящего как обычные гудки — это и есть шутка.
class CallRingingOutgoing extends CallState {
  const CallRingingOutgoing(this.call, {this.targetName});

  final Call call;
  final String? targetName;

  @override
  Call? get callOrNull => call;
}

class CallIncoming extends CallState {
  const CallIncoming(this.call, {this.callerName});

  final Call call;
  final String? callerName;

  @override
  Call? get callOrNull => call;
}

/// Социальная рулетка: ищем случайного собеседника.
class CallRedirecting extends CallState {
  const CallRedirecting(this.call);

  final Call call;

  @override
  Call? get callOrNull => call;
}

class CallActive extends CallState {
  const CallActive(this.call, {this.muted = false});

  final Call call;
  final bool muted;

  @override
  Call? get callOrNull => call;
}

class CallEnded extends CallState {
  const CallEnded(this.call, {this.message, this.excuse, this.showError = false});

  final Call? call;
  final String? message;
  final String? excuse;
  final bool showError;

  @override
  Call? get callOrNull => call;
}

// -------------------------------------------------------------------- bloc

class CallBloc extends Bloc<CallEvent, CallState> {
  CallBloc({
    required CallsRepository callsRepository,
    required FriendsRepository friendsRepository,
    required SicnorpAudioInjector injector,
    required ExcuseService excuses,
    required String myId,
  })  : _calls = callsRepository,
        _friends = friendsRepository,
        _injector = injector,
        _excuses = excuses,
        _myId = myId,
        super(const CallIdle()) {
    on<CallOutgoingRequested>(_onOutgoingRequested);
    on<CallIncomingReceived>(_onIncomingReceived);
    on<CallAccepted>(_onAccepted);
    on<CallDeclined>(_onDeclined);
    on<CallSicnorpChosen>(_onSicnorpChosen);
    on<CallHangupRequested>(_onHangup);
    on<CallMuteToggled>(_onMuteToggled);
    on<CallReset>(_onReset);
    on<_CallRowUpdated>(_onRowUpdated);
    on<_ChildCallArrived>(_onChildCall);

    _incomingSub = _calls
        .watchIncomingCalls(myId)
        .listen((call) => add(CallIncomingReceived(call)));
    _childSub = _calls
        .watchRedirectedChild(myId)
        .listen((call) => add(_ChildCallArrived(call)));
  }

  final CallsRepository _calls;
  final FriendsRepository _friends;
  final SicnorpAudioInjector _injector;
  final ExcuseService _excuses;
  final String _myId;

  WebRtcSignalingService? _signaling;
  StreamSubscription<Call>? _incomingSub;
  StreamSubscription<Call>? _childSub;
  StreamSubscription<Call>? _rowSub;

  /// Текущая WebRTC-сессия — нужна экрану звонка для удалённого потока.
  WebRtcSignalingService? get signaling => _signaling;

  Future<void> _disposeSignaling() async {
    await _rowSub?.cancel();
    _rowSub = null;
    await _signaling?.dispose();
    _signaling = null;
  }

  Future<void> _onOutgoingRequested(
    CallOutgoingRequested event,
    Emitter<CallState> emit,
  ) async {
    if (state is! CallIdle && state is! CallEnded) return;
    await _disposeSignaling();
    final signaling = WebRtcSignalingService(callsRepository: _calls, myId: _myId);
    _signaling = signaling;
    _rowSub = signaling.callUpdates.listen((call) => add(_CallRowUpdated(call)));
    try {
      final call = await signaling.startAsCaller(event.target.id);
      emit(CallRingingOutgoing(call, targetName: '@${event.target.username}'));
    } catch (e) {
      await _disposeSignaling();
      emit(CallEnded(null, message: 'Не удалось позвонить: ${_readable(e)}'));
    }
  }

  Future<void> _onIncomingReceived(
    CallIncomingReceived event,
    Emitter<CallState> emit,
  ) async {
    if (state is! CallIdle && state is! CallEnded) return;
    await _disposeSignaling();
    final caller = await _friends.profileById(event.call.callerId);
    emit(CallIncoming(event.call, callerName: caller == null ? null : '@${caller.username}'));
  }

  Future<void> _onAccepted(CallAccepted event, Emitter<CallState> emit) async {
    final incoming = state;
    if (incoming is! CallIncoming) return;
    final signaling = WebRtcSignalingService(callsRepository: _calls, myId: _myId);
    _signaling = signaling;
    _rowSub = signaling.callUpdates.listen((call) => add(_CallRowUpdated(call)));
    try {
      await signaling.startAsCallee(incoming.call.id);
      await signaling.accept();
      emit(CallActive(incoming.call));
    } catch (e) {
      await _disposeSignaling();
      try {
        await _calls.updateStatus(incoming.call.id, CallStatus.ended);
      } catch (_) {
        // Сеть недоступна — строку поправит таймаут у звонящего.
      }
      emit(CallEnded(incoming.call, message: 'Не удалось принять звонок: ${_readable(e)}'));
    }
  }

  Future<void> _onDeclined(CallDeclined event, Emitter<CallState> emit) async {
    final incoming = state;
    if (incoming is! CallIncoming) return;
    emit(CallEnded(incoming.call, message: 'Звонок отклонён'));
    try {
      await _calls.updateStatus(incoming.call.id, CallStatus.declined);
    } catch (_) {
      // Сеть недоступна — звонящий увидит таймаут.
    }
  }

  Future<void> _onSicnorpChosen(
    CallSicnorpChosen event,
    Emitter<CallState> emit,
  ) async {
    final incoming = state;
    if (incoming is! CallIncoming) return;
    final signaling = WebRtcSignalingService(callsRepository: _calls, myId: _myId);
    _signaling = signaling;
    try {
      // Подключение к медиа делает сам runner: сценариям 1, 4 и 5
      // WebRTC-сессия не нужна, 2 и 3 идут с «сырым» звуком.
      final runner = SicnorpScenarioRunner(
        signaling: signaling,
        injector: _injector,
        calls: _calls,
        excuses: _excuses,
      );
      final result = await runner.run(event.scenario, incoming.call);
      await _disposeSignaling();
      emit(CallEnded(incoming.call, message: result));
    } catch (e) {
      await _disposeSignaling();
      emit(CallEnded(incoming.call, message: 'Сценарий сорвался: ${_readable(e)}'));
    }
  }

  Future<void> _onHangup(CallHangupRequested event, Emitter<CallState> emit) async {
    final current = state;
    final call = current.callOrNull;
    final signaling = _signaling;
    if (signaling != null) {
      await signaling.hangup(CallStatus.ended);
    } else if (call != null) {
      try {
        await _calls.updateStatus(call.id, CallStatus.ended);
      } catch (_) {
        // Сеть недоступна.
      }
    }
    await _disposeSignaling();
    await _injector.stopAll();
    emit(CallEnded(call, message: 'Звонок завершён'));
  }

  Future<void> _onMuteToggled(CallMuteToggled event, Emitter<CallState> emit) async {
    final active = state;
    if (active is! CallActive || _signaling == null) return;
    final muted = await _signaling!.toggleMute();
    emit(CallActive(active.call, muted: muted));
  }

  Future<void> _onReset(CallReset event, Emitter<CallState> emit) async {
    await _disposeSignaling();
    emit(const CallIdle());
  }

  Future<void> _onRowUpdated(
    _CallRowUpdated event,
    Emitter<CallState> emit,
  ) async {
    if (_signaling == null) return;
    final call = event.call;

    switch (call.status) {
      case CallStatus.ringing:
      case CallStatus.sicnorpGhost:
        // Сценарий 1 «Бесконечный гудок»: sicnorp_ghost неотличим от гудков.
        if (state is CallRingingOutgoing) {
          emit(CallRingingOutgoing(call, targetName: _currentTargetName()));
        }
        return;
      case CallStatus.active:
        emit(CallActive(call));
        return;
      case CallStatus.declined:
        await _disposeSignaling();
        emit(CallEnded(call, message: 'Звонок отклонён'));
        return;
      case CallStatus.sicnorpSchrodinger:
        // Сценарий 2: звонящий видит фейковую ошибку соединения.
        await _disposeSignaling();
        emit(CallEnded(call, message: 'Ошибка соединения', showError: true));
        return;
      case CallStatus.sicnorpVoicemail:
        await _disposeSignaling();
        emit(CallEnded(call, message: 'Ваше сообщение принял голосовой секретарь'));
        return;
      case CallStatus.sicnorpExcuse:
        await _disposeSignaling();
        emit(CallEnded(
          call,
          message: 'Абонент не смог ответить',
          excuse: call.excuseText,
        ));
        return;
      case CallStatus.sicnorpRoulette:
      case CallStatus.redirected:
        // Сценарий 5: ждём дочерний звонок к случайному собеседнику.
        await _disposeSignaling();
        emit(CallRedirecting(call));
        return;
      case CallStatus.ended:
        await _disposeSignaling();
        emit(CallEnded(call, message: 'Звонок завершён'));
        return;
    }
  }

  Future<void> _onChildCall(
    _ChildCallArrived event,
    Emitter<CallState> emit,
  ) async {
    if (state is! CallRedirecting) return;
    await _disposeSignaling();
    final callee = await _friends.profileById(event.call.calleeId);
    final signaling = WebRtcSignalingService(callsRepository: _calls, myId: _myId);
    _signaling = signaling;
    _rowSub = signaling.callUpdates.listen((call) => add(_CallRowUpdated(call)));
    try {
      final call = await signaling.adoptChildCall(event.call);
      emit(CallRingingOutgoing(call, targetName: callee == null ? 'случайный незнакомец' : '@${callee.username}'));
    } catch (e) {
      await _disposeSignaling();
      emit(CallEnded(event.call, message: 'Рулетка не сработала: ${_readable(e)}'));
    }
  }

  String? _currentTargetName() {
    final current = state;
    if (current is CallRingingOutgoing) return current.targetName;
    return null;
  }

  String _readable(Object error) {
    return error.toString().replaceFirst(RegExp(r'^(StateError|Exception):\s*'), '');
  }

  @override
  Future<void> close() async {
    await _incomingSub?.cancel();
    await _childSub?.cancel();
    await _rowSub?.cancel();
    await _disposeSignaling();
    await _injector.stopAll();
    return super.close();
  }
}
