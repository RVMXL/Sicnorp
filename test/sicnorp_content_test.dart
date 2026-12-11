import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/data/content/sicnorp_content.dart';

void main() {
  group('Контент Sicnorp (ТЗ, раздел 7)', () {
    test('отмазки для сценария 4 уникальны и непусты', () {
      expect(kExcuseLines.toSet().length, kExcuseLines.length);
      for (final excuse in kExcuseLines) {
        expect(excuse.trim(), isNotEmpty);
      }
    });

    test('реплики секретаря для сценария 3 уникальны', () {
      expect(kSecretaryLines.toSet().length, kSecretaryLines.length);
      for (final line in kSecretaryLines) {
        expect(line.trim(), isNotEmpty);
      }
    });

    test('база отмазок не пуста', () {
      expect(kExcuseLines.length, greaterThan(5));
      expect(kSecretaryLines.length, greaterThan(2));
    });
  });
}
