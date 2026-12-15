import 'package:equatable/equatable.dart';

import 'mock_friend.dart';

/// Фаза симулируемого звонка в офлайн-демо.
enum CallPhase { idle, dialing, incoming, active, ended }

/// Причина завершения (для экрана «Разговор окончен»).
enum CallEndReason { declined, hangUp, neverAnswered }

/// Состояние звонка офлайн-демо.
///
/// Никакой БД: звонок живёт только в памяти MockCallService — это
/// симулятор входящего вызова от мок-контакта.
class CallFlow extends Equatable {
  const CallFlow({
    required this.phase,
    this.friend,
    this.endReason,
  });

  final CallPhase phase;
  final MockFriend? friend;
  final CallEndReason? endReason;

  const CallFlow.idle() : this(phase: CallPhase.idle);

  const CallFlow.dialing(MockFriend friend)
      : this(phase: CallPhase.dialing, friend: friend);

  const CallFlow.incoming(MockFriend friend)
      : this(phase: CallPhase.incoming, friend: friend);

  const CallFlow.active(MockFriend friend)
      : this(phase: CallPhase.active, friend: friend);

  const CallFlow.ended(MockFriend friend, CallEndReason reason)
      : this(
          phase: CallPhase.ended,
          friend: friend,
          endReason: reason,
        );

  @override
  List<Object?> get props => [phase, friend, endReason];
}
