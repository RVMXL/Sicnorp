import '../entities/call.dart';

/// Сигналинг звонков (ТЗ, раздел 6): SDP — в колонках строки `calls`,
/// ICE-кандидаты — в таблице `ice_candidates` (Supabase Realtime).
abstract interface class CallsRepository {
  Future<Call> placeCall({
    required String callerId,
    required String calleeId,
    required String offerSdp,
  });

  /// Дочерний звонок сценария 5 уже существует — звонящий прикладывает offer.
  Future<Call> attachOffer(String callId, String offerSdp);

  Future<Call> getCall(String callId);

  Future<Call> updateStatus(
    String callId,
    CallStatus status, {
    String? excuseText,
  });

  Future<Call> submitAnswer(String callId, String answerSdp);

  /// Входящие звонки для указанного вызываемого.
  Stream<Call> watchIncomingCalls(String calleeId);

  /// Дочерние звонки сценария 5 (перенаправление) для звонящего.
  Stream<Call> watchRedirectedChild(String callerId);

  /// Обновления строки конкретного звонка (статус, answer, redirect).
  Stream<Call> watchCall(String callId);

  Future<List<Map<String, dynamic>>> getIceCandidates(String callId, String myId);

  Stream<Map<String, dynamic>> watchIceCandidates(String callId, String myId);

  Future<void> sendIceCandidate({
    required String callId,
    required String senderId,
    required Map<String, dynamic> candidate,
  });

  /// Сценарий 5: RPC redirect_call_to_random_user(call_id).
  /// Возвращает id нового звонка или null, если пул пуст.
  Future<String?> redirectToRandomUser(String callId);
}
