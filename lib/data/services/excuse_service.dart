import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../content/sicnorp_content.dart';

/// Сценарий 4 «Алиби в один клик»: случайная отмазка.
/// Сначала берём из базы (RPC get_random_excuse), при недоступности —
/// локальный набор из [kExcuseLines].
class ExcuseService {
  ExcuseService(this._client);

  final SupabaseClient _client;
  final Random _random = Random();

  Future<String> randomExcuse() async {
    try {
      final excuse = await _client.rpc('get_random_excuse');
      if (excuse is String && excuse.isNotEmpty) return excuse;
    } catch (_) {
      // База недоступна — используем локальный набор.
    }
    return kExcuseLines[_random.nextInt(kExcuseLines.length)];
  }
}
