import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/domain/entities/call.dart';

void main() {
  group('CallStatus <-> БД', () {
    test('статусы звонка двусторонне маппятся в/из БД', () {
      for (final status in CallStatus.values) {
        expect(callStatusFromDb(callStatusToDb(status)), status);
      }
    });

    test('в БД статусы хранятся snake_case (ТЗ, раздел 8)', () {
      expect(callStatusToDb(CallStatus.sicnorpGhost), 'sicnorp_ghost');
      expect(callStatusToDb(CallStatus.sicnorpRoulette), 'sicnorp_roulette');
      expect(callStatusToDb(CallStatus.ringing), 'ringing');
    });

    test('неизвестный статус из БД безопасно маппится в ended', () {
      expect(callStatusFromDb('что-то_новое_из_будущего'), CallStatus.ended);
    });
  });

  group('Call', () {
    test('строка звонка читается из мапы БД', () {
      final call = Call.fromMap({
        'id': '11111111-1111-1111-1111-111111111111',
        'caller_id': 'aaaaaaaa-1111-1111-1111-111111111111',
        'callee_id': 'bbbbbbbb-1111-1111-1111-111111111111',
        'status': 'sicnorp_ghost',
      });
      expect(call.status, CallStatus.sicnorpGhost);
      expect(call.isSicnorp, isTrue);
      expect(call.excuseText, isNull);
    });

    test('отмазка сценария 4 читается из строки звонка', () {
      final call = Call.fromMap({
        'id': 'id',
        'caller_id': 'caller',
        'callee_id': 'callee',
        'status': 'sicnorp_excuse',
        'excuse_text': 'Кот сдал меня в такси.',
      });
      expect(call.status, CallStatus.sicnorpExcuse);
      expect(call.excuseText, 'Кот сдал меня в такси.');
    });

    test('обычные статусы не считаются sicnorp', () {
      final call = Call.fromMap({
        'id': 'id',
        'caller_id': 'caller',
        'callee_id': 'callee',
        'status': 'ringing',
      });
      expect(call.isSicnorp, isFalse);
    });
  });
}
