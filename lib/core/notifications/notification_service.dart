import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../../shared/models/document_model.dart';
import '../constants/app_constants.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  static NotificationService get instance => _instance;
  NotificationService._();

  static const _alertDays = [
    AppConstants.alertDays90,
    AppConstants.alertDays60,
    AppConstants.alertDays30,
    AppConstants.alertDays15,
    AppConstants.alertDays7,
  ];

  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // No Android 13+ a notificação só aparece se o usuário conceder a
    // permissão em runtime — a declaração no manifesto sozinha não basta.
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Falha ao solicitar permissão de notificação: $e');
    }
  }

  Future<void> scheduleDocumentAlerts(DocumentModel doc) async {
    if (doc.expiryDate == null || doc.id == null) return;

    for (final days in _alertDays) {
      final alertDate = doc.expiryDate!.subtract(Duration(days: days));
      if (alertDate.isAfter(DateTime.now())) {
        await _scheduleNotification(
          id: doc.id! * 100 + days,
          // Mensagem propositalmente genérica (não revela qual documento
          // nem a data): o objetivo é trazer o usuário de volta pro app,
          // onde estão os detalhes e o banner de patrocinador.
          title: '⚠️ Há pendências a resolver',
          body: 'Há pendências a resolver nos seus documentos. Abra o app para verificar.',
          scheduledDate: alertDate,
        );
      }
    }
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    final tzDate = tz.TZDateTime.from(scheduledDate, tz.local);
    const details = NotificationDetails(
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

    try {
      // Alertas de vencimento são avisados com dias de antecedência, então
      // não precisam de precisão ao minuto — inexact evita a necessidade da
      // permissão especial "Alarmes e lembretes" do Android 12+.
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tzDate,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Falha ao agendar notificação: $e');
    }
  }

  Future<void> cancelDocumentAlerts(int docId) async {
    for (final days in _alertDays) {
      await _plugin.cancel(docId * 100 + days);
    }
  }

  Future<void> showImmediate({required String title, required String body}) async {
    await _plugin.show(
      0,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'cac_docs',
          'Documentos CAC',
          channelDescription: 'Alertas de vencimento de documentos',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
