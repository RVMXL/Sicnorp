import 'package:flutter_test/flutter_test.dart';
import 'package:sicnorp/domain/entities/chaos_button.dart';
import 'package:sicnorp/l10n/app_l10n.dart';

/// Утверждённый глоссарий проекта (правило RU <-> EN):
/// в русской версии интерфейса — только левые названия, в английской —
/// только правые. Никакой транслитерации «-ит».
const ruGlossary = [
  'Сыклонить', 'Оротить', 'Хах', 'Лазорить', 'Зантерить', 'Стоббить',
  'Мандречить', 'Логлоп', 'Нобусить', 'Дариделить', 'Сталиозить',
  'Раггрить', 'Ширито', 'Томрин', 'Калала', 'Борик', 'Порить',
];

const enGlossary = [
  'Sicnorp', 'Orote', 'Hah', 'Lazor', 'Zanter', 'Stob', 'Mandrech',
  'Loglop', 'Nobuse', 'Daridel', 'Stalioze', 'Ragger', 'Shirito',
  'Tomrin', 'Kalala', 'Borik', 'Pord',
];

void main() {
  group('ChaosButton (17 кнопок пульта хаоса)', () {
    test('кнопок ровно 17', () {
      expect(ChaosButton.constellation.length, 17);
    });

    test('все действия уникальны и покрывают глоссарий', () {
      final actions = ChaosButton.constellation.map((b) => b.action).toSet();
      expect(actions.length, 17);
      expect(actions, ChaosAction.values.toSet());
    });

    test('цвета кнопок уникальны', () {
      final colors =
          ChaosButton.constellation.map((b) => b.color).toSet();
      expect(colors.length, 17);
    });

    test('у «Оротить» — серое кольцо (не заполнена)', () {
      final orote = ChaosButton.constellation
          .firstWhere((b) => b.action == ChaosAction.orote);
      expect(orote.filled, isFalse);
    });

    test('углы трубки уникальны (созвездие под разными углами)', () {
      final rotations =
          ChaosButton.constellation.map((b) => b.iconRotation).toSet();
      expect(rotations.length, 17);
    });
  });

  group('Глоссарий в локализации', () {
    test('RU-версия: названия строго из левой колонки глоссария', () {
      final names = ChaosAction.values
          .map((a) => SicnorpL10n.ru.chaosName(a))
          .toList();
      expect(names, ruGlossary);
    });

    test('EN-версия: названия строго из правой колонки глоссария', () {
      final names = ChaosAction.values
          .map((a) => SicnorpL10n.en.chaosName(a))
          .toList();
      expect(names, enGlossary);
    });

    test('в EN-названиях нет кириллицы (строгая сегрегация языков)', () {
      for (final a in ChaosAction.values) {
        final name = SicnorpL10n.en.chaosName(a);
        expect(name.contains(RegExp(r'[а-яА-ЯёЁ]')), isFalse,
            reason: 'EN name for $a must be latin: $name');
      }
    });

    test('в RU-названиях нет латинского глоссария (Syklonit запрещён)',
        () {
      for (final a in ChaosAction.values) {
        final name = SicnorpL10n.ru.chaosName(a);
        expect(
          name.contains(RegExp(r'[a-zA-Z]')),
          isFalse,
          reason: 'RU name for $a must be cyrillic, no Syklonit-style '
              'transliteration: $name',
        );
      }
    });

    test('у каждой кнопки есть описание и подсказка в обеих локалях', () {
      for (final a in ChaosAction.values) {
        for (final l10n in [SicnorpL10n.ru, SicnorpL10n.en]) {
          expect(l10n.chaosEffectTitle(a), isNotEmpty);
          expect(l10n.chaosDescription(a).length, greaterThan(40));
          expect(l10n.chaosRouting(a).length, 3);
        }
      }
    });
  });
}
