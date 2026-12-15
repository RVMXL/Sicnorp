import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/call_flow.dart';
import '../../../domain/entities/mock_friend.dart';
import '../../../domain/repositories/calls_repository.dart';

// ------------------------------------------------------------------ события

sealed class CallEvent {
  const CallEvent();
}

/// Пользователь просит мок-контакт «позвонить» ему.
class CallSimulateRequested extends CallEvent {
  const CallSimulateRequested(this.friend);

  final MockFriend friend;
}

class CallAccepted extends CallEvent {
  const CallAccepted();
}

class CallDeclined extends CallEvent {
  const CallDeclined();
}

class CallHangUpRequested extends CallEvent {
  const CallHangUpRequested();
}

/// Экран завершения закрыт — назад к списку друзей.
class CallReset extends CallEvent {
  const CallReset();
}

/// Внутреннее событие: репозиторий сообщил новое состояние звонка.
class _FlowChanged extends CallEvent {
  const _FlowChanged(this.flow);

  final CallFlow flow;
}

// ------------------------------------------------------------------ состояния

sealed class CallState {
  const CallState();
}

class CallIdle extends CallState {
  const CallIdle();
}

/// «Набор номера» перед симуляцией входящего.
class CallDialing extends CallState {
  const CallDialing(this.flow);

  final CallFlow flow;
}

class CallIncoming extends CallState {
  const CallIncoming(this.flow);

  final CallFlow flow;
}

class CallActive extends CallState {
  const CallActive(this.flow);

  final CallFlow flow;
}

class CallEnded extends CallState {
  const CallEnded(this.flow);

  final CallFlow flow;
}

/// Мост между [CallsRepository] (в офлайн-демо — MockCallService) и UI.
class CallBloc extends Bloc<CallEvent, CallState> {
  CallBloc(this._calls) : super(const CallIdle()) {
    on<CallSimulateRequested>(_onSimulate);
    on<CallAccepted>(_onAccepted);
    on<CallDeclined>(_onDeclined);
    on<CallHangUpRequested>(_onHangUp);
    on<CallReset>(_onReset);
    on<_FlowChanged>(_onFlowChanged);
    _subscription = _calls.flow.listen(_onRepositoryFlow);
  }

  final CallsRepository _calls;
  StreamSubscription<CallFlow>? _subscription;

  /// Поток репозитория живёт дольше блока: события приходят извне,
  /// поэтому их нельзя просто `add()` из обработчиков (may not add new
  /// events while processing) — кладём в микро-задачу.
  void _onRepositoryFlow(CallFlow flow) {
    scheduleMicrotask(() {
      if (!isClosed) add(_FlowChanged(flow));
    });
  }

  Future<void> _onFlowChanged(
    _FlowChanged event,
    Emitter<CallState> emit,
  ) async {
    final flow = event.flow;
    switch (flow.phase) {
      case CallPhase.dialing:
        emit(CallDialing(flow));
      case CallPhase.incoming:
        emit(CallIncoming(flow));
      case CallPhase.active:
        emit(CallActive(flow));
      case CallPhase.ended:
        emit(CallEnded(flow));
      case CallPhase.idle:
        if (state is! CallIdle) {
          emit(const CallIdle());
          await _calls.reset();
        }
    }
  }

  Future<void> _onSimulate(
    CallSimulateRequested event,
    Emitter<CallState> emit,
  ) =>
      _calls.simulateIncomingCall(event.friend);

  Future<void> _onAccepted(
    CallAccepted event,
    Emitter<CallState> emit,
  ) =>
      _calls.accept();

  Future<void> _onDeclined(
    CallDeclined event,
    Emitter<CallState> emit,
  ) =>
      _calls.decline();

  Future<void> _onHangUp(
    CallHangUpRequested event,
    Emitter<CallState> emit,
  ) =>
      _calls.hangUp();

  Future<void> _onReset(
    CallReset event,
    Emitter<CallState> emit,
  ) async {
    emit(const CallIdle());
    if (_calls.current.phase != CallPhase.idle) {
      await _calls.reset();
    }
  }

  /// Пауза рингтона (экран демонстрации эффекта поверх входящего звонка).
  Future<void> pauseRingtone() => _calls.setRingtonePaused(true);

  /// Возобновить рингтон после закрытия демонстрации.
  Future<void> resumeRingtone() => _calls.setRingtonePaused(false);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
