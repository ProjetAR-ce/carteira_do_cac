import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/notifications/notification_service.dart';
import 'feedback.dart';

/// Pede a permissão de notificação uma única vez, explicando antes para que
/// serve: ao salvar o primeiro documento com vencimento, que é quando o aviso
/// passa a fazer sentido.
///
/// O registro de "já perguntamos" é um arquivo próprio, fora do banco e do
/// backup: a permissão é do aparelho, não do acervo.
Future<void> askNotificationPermissionOnce(BuildContext context) async {
  final dir = await getApplicationSupportDirectory();
  final marker = File(p.join(dir.path, 'aviso_notificacao_perguntado'));
  if (await marker.exists()) return;
  // Quem já liberou (numa versão anterior, por exemplo) não precisa responder.
  if (await NotificationService.instance.hasPermission() || !context.mounted) return;

  final accepted = await confirmDialog(
    context,
    title: 'Quer ser avisado antes de vencer?',
    message: 'O app pode mandar uma notificação neste celular quando um documento estiver perto '
        'do vencimento. Se o celular pedir, toque em Permitir.',
    confirmLabel: 'Quero ser avisado',
    cancelLabel: 'Agora não',
  );
  await marker.create(recursive: true);

  final granted = accepted && await NotificationService.instance.requestPermission();
  if (!granted && context.mounted) {
    showMessage(
      context,
      'Sem notificações, os avisos de vencimento aparecem só ao abrir o app. '
      'Você pode mudar isso nos ajustes do celular.',
    );
  }
}
