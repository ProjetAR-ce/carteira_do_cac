import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../features/documents/data/document_share.dart';
import '../../features/documents/presentation/add_document_screen.dart';
import '../models/document_model.dart';
import 'app_card.dart';
import 'document_labels.dart';
import 'document_viewer_screen.dart';
import 'feedback.dart';
import 'status_badge.dart';

/// Abre o documento: o anexo em tela cheia ou, se ainda não houver anexo, a
/// edição, que é onde se anexa.
Future<void> openDocument(BuildContext context, DocumentModel doc, {String? weaponName}) {
  if (doc.photoPath == null) return editDocument(context, doc, weaponName: weaponName);
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => DocumentViewerScreen(title: documentTitle(doc), filePath: doc.photoPath!),
  ));
}

Future<void> editDocument(BuildContext context, DocumentModel doc, {String? weaponName}) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => AddDocumentScreen(weaponId: doc.weaponId, weaponName: weaponName, document: doc),
  ));
}

/// Cartão de documento, igual na tela inicial e no detalhe da arma. O toque
/// abre o anexo; os botões embaixo compartilham, editam e excluem.
class DocumentCard extends StatelessWidget {
  final DocumentModel doc;
  final String? weaponName;

  /// Apaga o documento. Só é chamado depois da confirmação.
  final Future<void> Function() onDelete;

  const DocumentCard({super.key, required this.doc, required this.onDelete, this.weaponName});

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Excluir documento?',
      message: '"${documentTitle(doc)}" e o arquivo anexado serão apagados deste celular. '
          'Não dá para desfazer.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await onDelete();
    } catch (_) {
      if (context.mounted) showMessage(context, 'Não foi possível excluir o documento. Tente de novo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = DocumentType.fromCode(doc.type);
    final status = doc.expiryStatus;
    final calm = status == ExpiryStatus.ok || status == ExpiryStatus.noExpiry;
    final title = documentTitle(doc);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 6, 4),
        borderColor: calm ? AppColors.border : status.color.withValues(alpha: 0.6),
        onTap: () => openDocument(context, doc, weaponName: weaponName),
        onLongPress: () => _confirmDelete(context),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(type.icon, color: AppColors.accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doc.expiryDate != null
                            ? expiryPhraseWithDate(doc.expiryDate!)
                            : 'Sem data de vencimento',
                        style: TextStyle(
                          color: calm ? AppColors.textSecondary : status.color,
                          fontSize: 13,
                        ),
                      ),
                      if (doc.photoPath == null)
                        const Text(
                          'Toque para anexar o PDF ou a foto',
                          style: TextStyle(color: AppColors.textDisabled, fontSize: 12),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(status: status, compact: true),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (doc.photoPath != null)
                        IconButton(
                          tooltip: 'Compartilhar $title',
                          icon: const Icon(Icons.share_rounded, size: 20, color: AppColors.accent),
                          onPressed: () => shareSafely(
                            context,
                            () => DocumentShare.share(
                              context,
                              doc.copyWith(title: title),
                              weaponName: weaponName,
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: 'Editar $title',
                        icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.textSecondary),
                        onPressed: () => editDocument(context, doc, weaponName: weaponName),
                      ),
                      IconButton(
                        tooltip: 'Excluir $title',
                        icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.statusUrgent),
                        onPressed: () => _confirmDelete(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
