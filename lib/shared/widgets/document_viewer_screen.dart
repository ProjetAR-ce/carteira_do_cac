import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import '../../core/utils/file_storage.dart';
import '../../features/documents/data/document_share.dart';
import 'dart:io';

/// Tela de visualização em tela cheia de um documento anexado — mostra a
/// imagem ou renderiza o PDF, dependendo do arquivo salvo.
class DocumentViewerScreen extends StatelessWidget {
  final String title;
  final String filePath;

  const DocumentViewerScreen({super.key, required this.title, required this.filePath});

  @override
  Widget build(BuildContext context) {
    final isPdf = FileStorage.isPdf(filePath);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Enviar / compartilhar',
            icon: const Icon(Icons.share_rounded),
            onPressed: () => DocumentShare.file(context, path: filePath, title: title),
          ),
        ],
      ),
      body: isPdf
          ? PDFView(filePath: filePath)
          : Center(child: InteractiveViewer(child: Image.file(File(filePath)))),
    );
  }
}
