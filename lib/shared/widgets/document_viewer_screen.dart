import 'package:flutter/material.dart';
import '../../features/documents/data/document_share.dart';
import 'attachment_view.dart';
import 'feedback.dart';

/// Tela de visualização em tela cheia de um documento anexado: mostra a
/// imagem ou renderiza o PDF, dependendo do arquivo salvo.
class DocumentViewerScreen extends StatelessWidget {
  final String title;
  final String filePath;

  const DocumentViewerScreen({super.key, required this.title, required this.filePath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title, maxLines: 2, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Compartilhar documento',
            icon: const Icon(Icons.share_rounded),
            onPressed: () => shareSafely(
              context,
              () => DocumentShare.file(context, path: filePath, title: title),
            ),
          ),
        ],
      ),
      body: SafeArea(child: AttachmentView(path: filePath, label: title)),
    );
  }
}
