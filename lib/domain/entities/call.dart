import 'package:equatable/equatable.dart';

/// Жизненный цикл звонка, включая исходы сценариев «Сыклонить»
/// (ТЗ, разделы 6–7). В БД хранится snake_case (см. callStatusToDb).
enum CallStatus {
  ringing,
  active,
  declined,
  ended,
  sicnorpGhost,
  sicnorpSchrodinger,
  sicnorpVoicemail,
  sicnorpExcuse,
  sicnorpRoulette,
  redirected,
}

CallStatus callStatusFromDb(String value) {
  switch (value) {
    case 'ringing':
      return CallStatus.ringing;
    case 'active':
      return CallStatus.active;
    case 'declined':
      return CallStatus.declined;
    case 'ended':
      return CallStatus.ended;
    case 'sicnorp_ghost':
      return CallStatus.sicnorpGhost;
    case 'sicnorp_schrodinger':
      return CallStatus.sicnorpSchrodinger;
    case 'sicnorp_voicemail':
      return CallStatus.sicnorpVoicemail;
    case 'sicnorp_excuse':
      return CallStatus.sicnorpExcuse;
    case 'sicnorp_roulette':
      return CallStatus.sicnorpRoulette;
    case 'redirected':
      return CallStatus.redirected;
    default:
      return CallStatus.ended;
  }
}

String callStatusToDb(CallStatus status) {
  switch (status) {
    case CallStatus.ringing:
      return 'ringing';
    case CallStatus.active:
      return 'active';
    case CallStatus.declined:
      return 'declined';
    case CallStatus.ended:
      return 'ended';
    case CallStatus.sicnorpGhost:
      return 'sicnorp_ghost';
    case CallStatus.sicnorpSchrodinger:
      return 'sicnorp_schrodinger';
    case CallStatus.sicnorpVoicemail:
      return 'sicnorp_voicemail';
    case CallStatus.sicnorpExcuse:
      return 'sicnorp_excuse';
    case CallStatus.sicnorpRoulette:
      return 'sicnorp_roulette';
    case CallStatus.redirected:
      return 'redirected';
  }
}

/// Строка звонка (таблица `calls`).
class Call extends Equatable {
  const Call({
    required this.id,
    required this.callerId,
    required this.calleeId,
    required this.status,
    this.parentCallId,
    this.redirectedTo,
    this.excuseText,
    this.offerSdp,
    this.answerSdp,
  });

  final String id;
  final String callerId;
  final String calleeId;
  final CallStatus status;
  final String? parentCallId;
  final String? redirectedTo;
  final String? excuseText;
  final String? offerSdp;
  final String? answerSdp;

  bool get isSicnorp {
    switch (status) {
      case CallStatus.sicnorpGhost:
      case CallStatus.sicnorpSchrodinger:
      case CallStatus.sicnorpVoicemail:
      case CallStatus.sicnorpExcuse:
      case CallStatus.sicnorpRoulette:
      case CallStatus.redirected:
        return true;
      default:
        return false;
    }
  }

  factory Call.fromMap(Map<String, dynamic> map) => Call(
        id: map['id'] as String,
        callerId: map['caller_id'] as String,
        calleeId: map['callee_id'] as String,
        status: callStatusFromDb(map['status'] as String? ?? 'ended'),
        parentCallId: map['parent_call_id'] as String?,
        redirectedTo: map['redirected_to'] as String?,
        excuseText: map['excuse_text'] as String?,
        offerSdp: map['offer_sdp'] as String?,
        answerSdp: map['answer_sdp'] as String?,
      );

  @override
  List<Object?> get props => [id, status, excuseText, redirectedTo];
}
