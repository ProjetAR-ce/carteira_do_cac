import 'package:carteira_cac/core/database/renewal_defaults.dart';
import 'package:carteira_cac/core/notifications/notification_service.dart';
import 'package:carteira_cac/core/utils/civil_date.dart';
import 'package:carteira_cac/shared/models/document_model.dart';
import 'package:flutter_test/flutter_test.dart';

DocumentModel _doc(DateTime? expiry) => DocumentModel(
      id: 1,
      weaponId: 2,
      type: 'CR',
      title: 'CR',
      expiryDate: expiry,
      photoPath: '/x/a.jpg',
      notes: 'obs',
      createdAt: DateTime(2026),
    );

void main() {
  group('datas por dia civil', () {
    test('a hora do dia não muda a conta', () {
      for (final hour in [0, 8, 23]) {
        final now = DateTime(2026, 12, 25, hour, 59);
        expect(CivilDate.daysBetween(now, DateTime(2026, 12, 26)), 1);
        expect(CivilDate.daysBetween(now, DateTime(2026, 12, 25)), 0);
        expect(CivilDate.daysBetween(now, DateTime(2026, 12, 24)), -1);
      }
      expect(CivilDate.daysBetween(DateTime(2027, 12, 31), DateTime(2028, 3, 1)), 61);
    });

    test('vence hoje ainda vale; venceu ontem é vencido', () {
      final today = CivilDate.shift(DateTime.now(), 0);
      expect(_doc(today).expiryStatus, ExpiryStatus.urgent);
      expect(_doc(today).daysUntilExpiry, 0);
      expect(_doc(CivilDate.shift(today, -1)).expiryStatus, ExpiryStatus.expired);
      expect(_doc(CivilDate.shift(today, 1)).daysUntilExpiry, 1);
      expect(_doc(null).expiryStatus, ExpiryStatus.noExpiry);
    });
  });

  test('copyWith limpa campo opcional com null e mantém os omitidos', () {
    final doc = _doc(DateTime(2027));
    final cleared = doc.copyWith(expiryDate: null, notes: null);
    expect(cleared.expiryDate, isNull);
    expect(cleared.notes, isNull);
    expect(cleared.photoPath, doc.photoPath);
    expect(cleared.weaponId, 2);
    expect(doc.copyWith(id: 9).expiryDate, DateTime(2027));
  });

  group('agenda de avisos', () {
    test('antes, no dia e depois de vencer, sempre às 9h', () {
      final dates = NotificationService.alertDates([DateTime(2027, 6, 1)], DateTime(2026, 12, 25));
      expect(dates, [
        DateTime(2027, 3, 3, 9),
        DateTime(2027, 4, 2, 9),
        DateTime(2027, 5, 2, 9),
        DateTime(2027, 5, 17, 9),
        DateTime(2027, 5, 25, 9),
        DateTime(2027, 6, 1, 9),
        DateTime(2027, 6, 8, 9),
      ]);
    });

    test('só futuras: aviso de hoje entra antes das 9h e sai depois', () {
      final expiry = [DateTime(2026, 12, 25)];
      expect(NotificationService.alertDates(expiry, DateTime(2026, 12, 25, 8)),
          [DateTime(2026, 12, 25, 9), DateTime(2027, 1, 1, 9)]);
      expect(NotificationService.alertDates(expiry, DateTime(2026, 12, 25, 10)), [DateTime(2027, 1, 1, 9)]);
      expect(NotificationService.alertDates(expiry, DateTime(2027, 2, 1)), isEmpty);
    });

    test('respeita o limite ficando com as mais próximas, sem ids repetidos', () {
      final now = DateTime(2026, 12, 25);
      final expiries = [for (var i = 0; i < 40; i++) CivilDate.shift(now, 400 - i * 5)];
      final dates = NotificationService.alertDates([...expiries, ...expiries], now);
      final all = NotificationService.alertDates(expiries, now, max: 10000);
      expect(dates, hasLength(NotificationService.maxScheduled));
      expect(dates, all.take(NotificationService.maxScheduled));
      expect({for (final d in all) NotificationService.alertId(d)}, hasLength(all.length));
    });
  });

  group('lista de renovação', () {
    test('a lista padrão não cita procedimentos antigos', () {
      final text = RenewalDefaults.titles.join('\n');
      expect(text, isNot(contains('SisGCorp')));
      expect(text, isNot(contains('local seguro')));
      expect(text, isNot(contains('relatório do app')));
      expect(text, contains('DSA'));
    });

    test('troca só os textos padrão antigos e preserva marcação e itens próprios', () {
      final rows = <Map<String, Object?>>[
        {'id': 1, 'title': 'Requerimento de renovação (SisGCorp)', 'done': 1, 'sort': 0},
        {'id': 2, 'title': 'Meu item', 'done': 1, 'sort': 1},
        {'id': 3, 'title': 'Declaração de local seguro do acervo', 'done': 0, 'sort': 7},
      ];
      final upgraded = RenewalDefaults.upgradeRows(rows);
      expect(upgraded, hasLength(5));
      expect(upgraded[0]['title'], RenewalDefaults.titles.first);
      expect(upgraded[0]['done'], 1);
      expect(upgraded[1], rows[1]);
      expect(upgraded[3]['sort'], 8);
      expect(RenewalDefaults.upgradeRows(upgraded), upgraded);
    });

    test('lista só com itens próprios fica igual', () {
      final rows = <Map<String, Object?>>[
        {'id': 2, 'title': 'Meu item', 'done': 0, 'sort': 1},
      ];
      expect(RenewalDefaults.upgradeRows(rows), rows);
    });
  });
}
