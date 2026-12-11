import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/call.dart';
import '../../domain/repositories/calls_repository.dart';

class CallsRepositoryImpl implements CallsRepository {
  CallsRepositoryImpl(this._client);

  final SupabaseClient _client;

  @override
  Future<Call> placeCall({
    required String callerId,
    required String calleeId,
    required String offerSdp,
  }) async {
    final row = await _client
        .from('calls')
        .insert({
          'caller_id': callerId,
          'callee_id': calleeId,
          'status': 'ringing',
          'offer_sdp': offerSdp,
        })
        .select()
        .single();
    return Call.fromMap(row);
  }

  @override
  Future<Call> attachOffer(String callId, String offerSdp) async {
    final row = await _client
        .from('calls')
        .update({
          'offer_sdp': offerSdp,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', callId)
        .select()
        .single();
    return Call.fromMap(row);
  }

  @override
  Future<Call> getCall(String callId) async {
    final row =
        await _client.from('calls').select().eq('id', callId).single();
    return Call.fromMap(row);
  }

  @override
  Future<Call> updateStatus(
    String callId,
    CallStatus status, {
    String? excuseText,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final patch = <String, dynamic>{'status': callStatusToDb(status)};
    if (excuseText != null) patch['excuse_text'] = excuseText;
    if (status == CallStatus.ended || status == CallStatus.declined) {
      patch['ended_at'] = now;
    }
    final row = await _client
        .from('calls')
        .update(patch)
        .eq('id', callId)
        .select()
        .single();
    return Call.fromMap(row);
  }

  @override
  Future<Call> submitAnswer(String callId, String answerSdp) async {
    final row = await _client
        .from('calls')
        .update({
          'status': 'active',
          'answer_sdp': answerSdp,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', callId)
        .select()
        .single();
    return Call.fromMap(row);
  }

  /// Postgres Changes -> Stream (входящие звонки).
  @override
  Stream<Call> watchIncomingCalls(String calleeId) {
    final controller = StreamController<Call>.broadcast();
    final channel = _client
        .channel('incoming-calls-$calleeId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'calls',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'callee_id', value: calleeId),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isEmpty) return;
            if (row['status'] == 'ringing') {
              controller.add(Call.fromMap(row));
            }
          },
        )
        .subscribe();

    controller.onCancel = () async {
      await _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Stream<Call> watchRedirectedChild(String callerId) {
    final controller = StreamController<Call>.broadcast();
    final channel = _client
        .channel('redirected-calls-$callerId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'calls',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'caller_id', value: callerId),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isEmpty) return;
            if (row['parent_call_id'] != null) {
              controller.add(Call.fromMap(row));
            }
          },
        )
        .subscribe();

    controller.onCancel = () async {
      await _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Stream<Call> watchCall(String callId) {
    final controller = StreamController<Call>.broadcast();
    final channel = _client
        .channel('call-$callId')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'calls',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'id', value: callId),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isEmpty) return;
            controller.add(Call.fromMap(row));
          },
        )
        .subscribe();

    controller.onCancel = () async {
      await _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Future<List<Map<String, dynamic>>> getIceCandidates(
    String callId,
    String myId,
  ) async {
    final rows = await _client
        .from('ice_candidates')
        .select('sender_id, candidate')
        .eq('call_id', callId)
        .order('id');
    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      if (row['sender_id'] == myId) continue;
      final candidate = row['candidate'];
      if (candidate is Map) {
        result.add(Map<String, dynamic>.from(candidate));
      }
    }
    return result;
  }

  @override
  Stream<Map<String, dynamic>> watchIceCandidates(String callId, String myId) {
    final controller = StreamController<Map<String, dynamic>>.broadcast();
    final channel = _client
        .channel('ice-$callId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'ice_candidates',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'call_id', value: callId),
          callback: (payload) {
            final row = payload.newRecord;
            if (row.isEmpty || row['sender_id'] == myId) return;
            final candidate = row['candidate'];
            if (candidate is Map) {
              controller.add(Map<String, dynamic>.from(candidate));
            }
          },
        )
        .subscribe();

    controller.onCancel = () async {
      await _client.removeChannel(channel);
    };
    return controller.stream;
  }

  @override
  Future<void> sendIceCandidate({
    required String callId,
    required String senderId,
    required Map<String, dynamic> candidate,
  }) async {
    await _client.from('ice_candidates').insert({
      'call_id': callId,
      'sender_id': senderId,
      'candidate': candidate,
    });
  }

  @override
  Future<String?> redirectToRandomUser(String callId) async {
    final result = await _client.rpc(
      'redirect_call_to_random_user',
      params: {'p_call_id': callId},
    );
    if (result == null) return null;
    return result as String?;
  }
}
