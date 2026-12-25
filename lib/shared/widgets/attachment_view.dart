import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/file_storage.dart';

/// Mostra a foto ou o PDF anexado. Arquivo ausente ou corrompido vira um
/// aviso claro (ou o [fallback] informado), nunca uma tela preta.
class AttachmentView extends StatefulWidget {
  final String? path;

  /// Descrição para leitores de tela.
  final String label;

  /// Monta o que aparece quando não há como mostrar o arquivo.
  final Widget Function(BuildContext context, String reason)? fallback;

  const AttachmentView({super.key, required this.path, required this.label, this.fallback});

  static const missingMessage =
      'O arquivo deste documento não foi encontrado no celular. Edite o documento e anexe de novo.';
  static const brokenMessage =
      'Não foi possível abrir este arquivo. Ele pode estar danificado. Edite o documento e anexe de novo.';
  static const noneMessage = 'Nenhuma foto ou PDF anexado a este documento.';

  @override
  State<AttachmentView> createState() => _AttachmentViewState();
}

class _AttachmentViewState extends State<AttachmentView> {
  late bool _exists = _check();
  bool _broken = false;

  bool _check() {
    final path = widget.path;
    if (path == null) return false;
    try {
      return File(path).existsSync();
    } catch (_) {
      return false;
    }
  }

  @override
  void didUpdateWidget(AttachmentView old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) {
      _exists = _check();
      _broken = false;
    }
  }

  void _markBroken() {
    if (mounted && !_broken) setState(() => _broken = true);
  }

  Widget _fallback(String reason) {
    final builder = widget.fallback;
    if (builder != null) return builder(context, reason);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Icon(Icons.broken_image_outlined, size: 56, color: AppColors.textDisabled),
            const SizedBox(height: 16),
            Text(
              reason,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    if (path == null) return _fallback(AttachmentView.noneMessage);
    if (!_exists) return _fallback(AttachmentView.missingMessage);
    if (_broken) return _fallback(AttachmentView.brokenMessage);

    if (FileStorage.isPdf(path)) {
      return Semantics(
        label: '${widget.label}, documento em PDF',
        child: PDFView(
          key: ValueKey(path),
          filePath: path,
          onError: (_) => _markBroken(),
          onPageError: (_, _) => _markBroken(),
        ),
      );
    }
    return Center(
      child: InteractiveViewer(
        maxScale: 6,
        child: Image.file(
          File(path),
          semanticLabel: '${widget.label}, foto do documento',
          errorBuilder: (_, _, _) => _fallback(AttachmentView.brokenMessage),
        ),
      ),
    );
  }
}
