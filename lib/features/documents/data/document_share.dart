import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/document_model.dart';

/// Envia o arquivo do documento (foto ou PDF) pelo menu de compartilhamento
/// do celular — WhatsApp, e-mail, Drive, impressão... É o caminho que o CAC
/// usa para mandar o CRAF ao despachante ou a guia para o clube, sem
/// precisar procurar o arquivo na galeria.
class DocumentShare {
  DocumentShare._();

  static Future<void> share(
    BuildContext context,
    DocumentModel doc, {
    String? weaponName,
  }) async {
    final subject = weaponName != null ? '${doc.title} — $weaponName' : doc.title;
    final extra = doc.expiryDate != null
        ? ' · vence em ${DateFormat('dd/MM/yyyy').format(doc.expiryDate!)}'
        : '';
    await file(context, path: doc.photoPath, title: '$subject$extra');
  }

  /// Mesma coisa, para quando só se tem o arquivo em mãos — ex: dentro do
  /// visualizador em tela cheia.
  static Future<void> file(
    BuildContext context, {
    required String? path,
    required String title,
  }) async {
    if (path == null || !await File(path).exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Este documento não tem foto nem PDF anexado para enviar.'),
          backgroundColor: AppColors.surfaceCard,
        ));
      }
      return;
    }

    await Share.shareXFiles(
      [XFile(path)],
      text: '$title\nEnviado pelo app Carteira do CAC',
      subject: title,
    );
  }
}
