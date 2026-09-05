import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_storage.dart';
import '../../../shared/models/document_model.dart';
import '../../documents/presentation/providers/document_provider.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';
import '../../documents/data/document_share.dart';

/// Modo abordagem: os documentos essenciais em tela cheia, na ordem que a
/// fiscalização costuma pedir (CR primeiro, depois os documentos de cada
/// arma), para mostrar rapidamente sem navegar pelo app.
class ApproachScreen extends ConsumerStatefulWidget {
  const ApproachScreen({super.key});

  @override
  ConsumerState<ApproachScreen> createState() => _ApproachScreenState();
}

class _ApproachScreenState extends ConsumerState<ApproachScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docsAsync = ref.watch(allDocumentsProvider);
    final weapons = ref.watch(weaponsProvider).valueOrNull ?? [];
    final weaponNames = {for (final w in weapons) w.id!: w.name};

    return Scaffold(
      backgroundColor: Colors.black,
      body: docsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
        error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppColors.statusUrgent))),
        data: (allDocs) {
          final docs = _sortForApproach(List.of(allDocs));
          if (docs.isEmpty) return _buildEmpty();
          return Stack(
            children: [
              PageView.builder(
                controller: _controller,
                itemCount: docs.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _buildPage(docs[i]),
              ),
              _buildTopBar(docs, weaponNames),
            ],
          );
        },
      ),
    );
  }

  /// CR primeiro, depois demais documentos pessoais, depois os de cada arma.
  List<DocumentModel> _sortForApproach(List<DocumentModel> docs) {
    int rank(DocumentModel d) {
      if (d.weaponId == null && d.type == DocumentType.cr.code) return 0;
      if (d.weaponId == null) return 1;
      return 2;
    }

    docs.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final w = (a.weaponId ?? 0).compareTo(b.weaponId ?? 0);
      if (w != 0) return w;
      return a.type.compareTo(b.type);
    });
    return docs;
  }

  Widget _buildPage(DocumentModel doc) {
    final path = doc.photoPath;
    if (path == null || !File(path).existsSync()) {
      return _buildTextOnlyPage(doc);
    }
    final isPdf = FileStorage.isPdf(path);
    return isPdf
        ? PDFView(filePath: path)
        : Center(
            child: InteractiveViewer(
              child: Image.file(File(path)),
            ),
          );
  }

  /// Documento sem foto/PDF anexado (ou com arquivo que sumiu do disco):
  /// mostra os dados que o app tem, em vez de deixar a tela em branco —
  /// era isso que fazia a Abordagem parecer "quebrada" quando o usuário
  /// não anexava imagem (algo opcional no cadastro).
  Widget _buildTextOnlyPage(DocumentModel doc) {
    final docType = DocumentType.fromCode(doc.type);
    final fmt = DateFormat('dd/MM/yyyy');
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(docType.icon, size: 72, color: AppColors.accent),
            const SizedBox(height: 20),
            Text(
              doc.title,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 22),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            if (doc.expiryDate != null)
              Text(
                'Válido até ${fmt.format(doc.expiryDate!)}',
                style: TextStyle(color: doc.expiryStatus.color, fontSize: 15, fontWeight: FontWeight.w600),
              )
            else
              const Text('Sem validade definida', style: TextStyle(color: AppColors.textDisabled, fontSize: 15)),
            const SizedBox(height: 16),
            const Text(
              'Nenhuma foto ou PDF anexado a este documento.',
              style: TextStyle(color: AppColors.textDisabled, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(List<DocumentModel> docs, Map<int, String> weaponNames) {
    final doc = docs[_page];
    final docType = DocumentType.fromCode(doc.type);
    final fmt = DateFormat('dd/MM/yyyy');
    final owner = doc.weaponId != null ? weaponNames[doc.weaponId] : null;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(docType.icon, color: AppColors.accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${doc.title}${owner != null ? ' — $owner' : ''}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (doc.expiryDate != null)
                    Text(
                      'Válido até ${fmt.format(doc.expiryDate!)}',
                      style: TextStyle(color: doc.expiryStatus.color, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ),
            Text(
              '${_page + 1}/${docs.length}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => DocumentShare.share(context, doc, weaponName: owner),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.share_rounded, color: AppColors.accent, size: 20),
              ),
            ),
            const SizedBox(width: 2),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, color: Colors.white, size: 22),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.badge_outlined, size: 52, color: AppColors.textDisabled),
              const SizedBox(height: 12),
              const Text(
                'Nenhum documento cadastrado',
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 15),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text(
                'Cadastre seus documentos (CR, CRAF, Guia de Tráfego...) para exibi-los aqui rapidamente numa abordagem.',
                style: TextStyle(color: AppColors.textDisabled, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Voltar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
