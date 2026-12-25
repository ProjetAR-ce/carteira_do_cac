import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../shared/models/document_model.dart';
import '../constants/app_constants.dart';
import '../database/database_helper.dart';
import '../utils/civil_date.dart';

/// Avisos de vencimento, agendados no próprio aparelho.
///
/// A mensagem é genérica, então documentos com aviso no mesmo dia geram uma
/// notificação só. Por isso a agenda é sempre refeita inteira a partir do
/// banco: incluir, editar, excluir ou restaurar resultam na mesma operação.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  static NotificationService get instance => _instance;
  NotificationService._();

  /// Dias em relação ao vencimento: antes, no dia (0) e depois (negativo).
  static const alertOffsets = [
    AppConstants.alertDays90,
    AppConstants.alertDays60,
    AppConstants.alertDays30,
    AppConstants.alertDays15,
    AppConstants.alertDays7,
    0,
    -7,
  ];

  static const _alertHour = 9;

  /// O iPhone guarda no máximo 64 notificações futuras; as mais distantes
  /// entram na agenda quando o app é aberto de novo.
  static const maxScheduled = 60;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'cac_docs',
      'Documentos CAC',
      channelDescription: 'Alertas de vencimento de documentos',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    ),
    iOS: DarwinNotificationDetails(),
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;
  Future<void> _queue = Future.value();
  Future<void>? _waiting;

  /// Prepara o plugin. Não pede permissão: isso é do [requestPermission],
  /// num momento em que a pessoa entende o motivo.
  Future<void> init() => _initializing ??= _init();

  Future<void> _init() async {
    try {
      await _plugin.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
    } catch (e) {
      debugPrint('Falha ao iniciar notificações: $e');
      _initializing = null;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// Pede a permissão ao sistema e diz se ficou concedida. Se a pessoa já
  /// recusou antes, o sistema não mostra o pedido de novo e volta `false`.
  Future<bool> requestPermission() async {
    try {
      await init();
      final granted = Platform.isIOS
          ? await _ios?.requestPermissions(alert: true, badge: true, sound: true)
          : await _android?.requestNotificationsPermission();
      if (granted != true) return false;
      await rescheduleAll();
      return true;
    } catch (e) {
      debugPrint('Falha ao solicitar permissão de notificação: $e');
      return false;
    }
  }

  Future<bool> hasPermission() async {
    try {
      await init();
      return Platform.isIOS
          ? (await _ios?.checkPermissions())?.isEnabled ?? false
          : await _android?.areNotificationsEnabled() ?? false;
    } catch (e) {
      debugPrint('Falha ao consultar permissão de notificação: $e');
      return false;
    }
  }

  /// Refaz a agenda conforme o banco. Chamadas em sequência se juntam numa só.
  Future<void> rescheduleAll() {
    return _waiting ??= _queue = _queue.then((_) {
      _waiting = null;
      return _reschedule();
    });
  }

  /// Chamar depois de gravar o documento.
  Future<void> scheduleDocumentAlerts(DocumentModel doc) => rescheduleAll();

  /// Chamar depois de excluir (ou tirar o vencimento) do documento.
  Future<void> cancelDocumentAlerts(int docId) => rescheduleAll();

  /// Datas dos avisos: às 9h locais, sem repetir dia, só futuras e só as
  /// [max] mais próximas.
  @visibleForTesting
  static List<DateTime> alertDates(Iterable<DateTime> expiries, DateTime now, {int max = maxScheduled}) {
    final dates = {
      for (final expiry in expiries)
        for (final days in alertOffsets) CivilDate.shift(expiry, -days, hour: _alertHour),
    }.where((d) => d.isAfter(now)).toList()
      ..sort();
    return dates.take(max).toList();
  }

  /// Um id por dia do calendário: nunca repete dentro da agenda.
  @visibleForTesting
  static int alertId(DateTime date) => CivilDate.daysBetween(DateTime(2000), date);

  Future<void> _reschedule() async {
    final List<DateTime> dates;
    try {
      dates = alertDates(await _expiryDates(), DateTime.now());
      await init();
    } catch (e) {
      debugPrint('Falha ao refazer a agenda de avisos: $e');
      return;
    }
    await _cancelPending();
    for (final date in dates) {
      try {
        // O instante já sai certo do horário local do aparelho; UTC aqui é só
        // a forma de transportá-lo. "Inexact" dispensa a permissão especial de
        // alarmes do Android 12+, e o aviso não precisa de precisão de minuto.
        await _plugin.zonedSchedule(
          alertId(date),
          '⚠️ Há pendências a resolver',
          // Propositalmente genérica: não revela documento nem data na tela
          // bloqueada; os detalhes estão dentro do app.
          'Há pendências a resolver nos seus documentos. Abra o app para verificar.',
          tz.TZDateTime.from(date, tz.UTC),
          _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e) {
        debugPrint('Falha ao agendar notificação: $e');
      }
    }
  }

  /// Cancela só o que ainda não apareceu (inclusive os avisos agendados por
  /// versões anteriores), sem apagar o que já está na central de avisos.
  Future<void> _cancelPending() async {
    try {
      for (final pending in await _plugin.pendingNotificationRequests()) {
        await _plugin.cancel(pending.id);
      }
    } catch (e) {
      debugPrint('Falha ao listar avisos agendados: $e');
      try {
        await _plugin.cancelAll();
      } catch (e) {
        debugPrint('Falha ao cancelar avisos: $e');
      }
    }
  }

  Future<List<DateTime>> _expiryDates() async {
    final db = await DatabaseHelper.instance.database;
    final rows = await db.query('documents', columns: ['expiry_date'], where: 'expiry_date IS NOT NULL');
    return [
      for (final row in rows)
        ?DateTime.tryParse(row['expiry_date'] as String),
    ];
  }
}
