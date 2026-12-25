import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/file_storage.dart';
import 'feedback.dart';

/// Anexo em edição num formulário.
///
/// O arquivo que já estava salvo ([original]) nunca é apagado aqui: quem o
/// remove é o provider, depois que a troca foi gravada no banco. Este objeto
/// só limpa os arquivos criados durante a edição e que não ficaram em uso.
/// Assim, trocar a foto e desistir não perde a anterior.
class AttachmentDraft {
  final String? original;
  final Future<void> Function(String?) _delete;
  final Set<String> _created = {};
  String? _current;

  AttachmentDraft(this.original, {Future<void> Function(String?)? delete})
      : _current = original,
        _delete = delete ?? FileStorage.deleteFile;

  String? get current => _current;
  bool get changed => _current != original;

  Future<void> replace(String newPath) async {
    _created.add(newPath);
    _current = newPath;
    await _deleteCreatedExcept(newPath);
  }

  Future<void> remove() async {
    _current = null;
    await _deleteCreatedExcept(null);
  }

  /// O registro foi gravado: o anexo atual passa a pertencer a ele.
  Future<void> commit() async {
    final keep = _current;
    _created.remove(keep);
    await _deleteCreatedExcept(keep);
  }

  /// A pessoa saiu sem salvar.
  Future<void> discard() => _deleteCreatedExcept(null);

  Future<void> _deleteCreatedExcept(String? keep) async {
    final unused = _created.where((p) => p != keep).toList();
    _created.removeAll(unused);
    for (final path in unused) {
      await _delete(path);
    }
  }
}

enum _AttachmentAction { pdf, camera, gallery, remove }

/// Abre as opções de anexo e aplica a escolha em [draft]. Devolve true quando
/// o anexo mudou. Erros viram mensagem na tela; nada é lançado para fora.
Future<bool> editAttachment(
  BuildContext context,
  AttachmentDraft draft, {
  bool allowPdf = false,
  int imageQuality = 90,
}) async {
  final action = await showModalBottomSheet<_AttachmentAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (ctx) {
      Widget option(
        IconData icon,
        String label,
        _AttachmentAction value, {
        String? hint,
        Color color = AppColors.accent,
      }) {
        return ListTile(
          minTileHeight: 56,
          leading: Icon(icon, color: color),
          title: Text(label, style: const TextStyle(color: AppColors.textPrimary)),
          subtitle: hint == null
              ? null
              : Text(hint, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          onTap: () => Navigator.pop(ctx, value),
        );
      }

      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (allowPdf)
                option(
                  Icons.picture_as_pdf_rounded,
                  'Anexar PDF dos arquivos',
                  _AttachmentAction.pdf,
                  hint: 'De preferência, o original emitido pelo órgão',
                ),
              option(Icons.camera_alt_rounded, 'Tirar foto', _AttachmentAction.camera),
              option(Icons.photo_library_rounded, 'Escolher da galeria', _AttachmentAction.gallery),
              if (draft.current != null)
                option(
                  Icons.delete_outline_rounded,
                  allowPdf ? 'Remover anexo' : 'Remover foto',
                  _AttachmentAction.remove,
                  color: AppColors.statusUrgent,
                ),
            ],
          ),
        ),
      );
    },
  );
  if (action == null || !context.mounted) return false;

  try {
    if (action == _AttachmentAction.remove) {
      await draft.remove();
      return true;
    }

    String? picked;
    if (action == _AttachmentAction.pdf) {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result == null) return false;
      picked = result.files.single.path;
      if (!FileStorage.isPdf(picked)) {
        if (context.mounted) showMessage(context, 'Escolha um arquivo em PDF.');
        return false;
      }
    } else {
      final file = await ImagePicker().pickImage(
        source: action == _AttachmentAction.camera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: imageQuality,
      );
      picked = file?.path;
    }
    if (picked == null) return false;

    final saved = await FileStorage.persistFile(picked);
    if (!context.mounted) {
      await FileStorage.deleteFile(saved);
      return false;
    }
    await draft.replace(saved);
    return true;
  } on PlatformException catch (e) {
    if (context.mounted) showMessage(context, attachmentErrorMessage(e.code));
  } catch (_) {
    if (context.mounted) showMessage(context, attachmentErrorMessage(null));
  }
  return false;
}

/// Traduz o código do seletor de imagens para uma orientação útil.
String attachmentErrorMessage(String? code) {
  if (code != null && code.startsWith('camera_access')) {
    return 'O app está sem permissão para usar a câmera. Libere nos ajustes do celular, '
        'em Carteira do CAC, ou escolha uma foto da galeria.';
  }
  if (code != null && code.startsWith('photo_access')) {
    return 'O app está sem permissão para abrir as fotos. Libere nos ajustes do celular, '
        'em Carteira do CAC, ou tire uma foto.';
  }
  if (code == 'no_available_camera') return 'Não encontramos uma câmera neste aparelho.';
  return 'Não foi possível anexar o arquivo. Verifique se há espaço no celular e tente de novo.';
}
