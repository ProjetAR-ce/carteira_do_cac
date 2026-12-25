import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/share_origin.dart';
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
    await file(context, path: doc.photoPath, title: '$subject$extra', name: subject);
  }

  /// Mesma coisa, para quando só se tem o arquivo em mãos — ex: dentro do
  /// visualizador em tela cheia.
  static Future<void> file(
    BuildContext context, {
    required String? path,
    required String title,
    String? name,
  }) async {
    final origin = shareOrigin(context);
    if (path == null || !await File(path).exists()) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Este documento não tem foto nem PDF anexado para enviar.'),
          backgroundColor: AppColors.surfaceCard,
        ));
      }
      return;
    }

    final shareable = await _friendlyCopy(File(path), name ?? title);
    await Share.shareXFiles(
      [XFile(shareable.path)],
      text: '$title\nEnviado pelo app Carteira do CAC',
      subject: title,
      sharePositionOrigin: origin,
    );
  }

  /// Nome de arquivo que qualquer celular aceita, a partir do título.
  static String fileName(String title, String extension) {
    final clean = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final short = String.fromCharCodes(clean.runes.take(80)).trim();
    return '${short.isEmpty ? 'Documento' : short}$extension';
  }

  /// No aparelho o anexo tem um nome interno (código). Para quem recebe, vai
  /// uma cópia temporária com o nome do documento. A cópia anterior é apagada
  /// a cada envio, para não acumular documentos na pasta temporária.
  static Future<File> _friendlyCopy(File source, String title) async {
    try {
      final dir = Directory(p.join((await getTemporaryDirectory()).path, 'enviar'));
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      return await source.copy(p.join(dir.path, fileName(title, p.extension(source.path))));
    } on FileSystemException {
      return source;
    }
  }
}
