import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/document_model.dart';
import '../../../shared/widgets/attachment_view.dart';
import '../../../shared/widgets/document_labels.dart';
import '../../../shared/widgets/feedback.dart';
import '../../documents/data/document_share.dart';
import '../../documents/presentation/providers/document_provider.dart';
import '../../legal/data/legal_texts.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';

/// Galeria de documentos: tudo em tela cheia, com o CR primeiro e depois os
/// documentos de cada arma, para mostrar sem navegar pelo app.
class DocumentGalleryScreen extends ConsumerStatefulWidget {
  const DocumentGalleryScreen({super.key});

  @override
  ConsumerState<DocumentGalleryScreen> createState() => _DocumentGalleryScreenState();
}

class _DocumentGalleryScreenState extends ConsumerState<DocumentGalleryScreen> {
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

  void _goTo(int page) => _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );

  @override
  Widget build(BuildContext context) {
    final weapons = ref.watch(weaponsProvider).valueOrNull ?? [];
    final weaponNames = {for (final w in weapons) w.id: w.name};

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: ref.watch(allDocumentsProvider).when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
              error: (_, _) => _withClose(
                ErrorNotice(
                  message: 'Não foi possível carregar seus documentos.',
                  onRetry: () => ref.invalidate(allDocumentsProvider),
                ),
              ),
              data: (all) {
                if (all.isEmpty) return _withClose(const _EmptyGallery());
                final docs = sortForGallery(all);
                // A lista pode encolher enquanto a tela está aberta.
                final page = _page.clamp(0, docs.length - 1);
                final doc = docs[page];
                return Column(
                  children: [
                    _buildTopBar(doc, weaponNames[doc.weaponId]),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: docs.length,
                        onPageChanged: (i) => setState(() => _page = i),
                        itemBuilder: (_, i) => AttachmentView(
                          key: ValueKey(docs[i].id),
                          path: docs[i].photoPath,
                          label: documentTitle(docs[i]),
                          fallback: (_, reason) => _TextOnlyPage(doc: docs[i], reason: reason),
                        ),
                      ),
                    ),
                    const _GalleryNote(),
                    _buildBottomBar(page, docs.length),
                  ],
                );
              },
            ),
      ),
    );
  }

  Widget _withClose(Widget child) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: 'Fechar',
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Expanded(child: Center(child: SingleChildScrollView(child: child))),
      ],
    );
  }

  Widget _buildTopBar(DocumentModel doc, String? owner) {
    final title = documentTitle(doc);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  [title, ?owner].join(' - '),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (doc.expiryDate != null)
                  Text(
                    expiryPhraseWithDate(doc.expiryDate!),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: doc.expiryStatus.color, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
          if (doc.photoPath != null)
            IconButton(
              tooltip: 'Compartilhar documento',
              icon: const Icon(Icons.share_rounded, color: AppColors.accent),
              onPressed: () => shareSafely(
                context,
                () => DocumentShare.share(context, doc.copyWith(title: title), weaponName: owner),
              ),
            ),
          IconButton(
            tooltip: 'Fechar',
            icon: const Icon(Icons.close_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  /// Botões além do gesto de arrastar: em PDF o arrasto rola o documento.
  Widget _buildBottomBar(int page, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'Documento anterior',
          color: Colors.white,
          disabledColor: Colors.white24,
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
          onPressed: page > 0 ? () => _goTo(page - 1) : null,
        ),
        Text(
          '${page + 1}/$count',
          semanticsLabel: 'Documento ${page + 1} de $count',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
        ),
        IconButton(
          tooltip: 'Próximo documento',
          color: Colors.white,
          disabledColor: Colors.white24,
          icon: const Icon(Icons.chevron_right_rounded, size: 30),
          onPressed: page < count - 1 ? () => _goTo(page + 1) : null,
        ),
      ],
    );
  }
}

/// CR primeiro, depois os demais documentos pessoais, depois os de cada arma.
List<DocumentModel> sortForGallery(List<DocumentModel> docs) {
  int rank(DocumentModel d) {
    if (d.weaponId != null) return 2;
    return d.type == DocumentType.cr.code ? 0 : 1;
  }

  return List.of(docs)
    ..sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      final w = (a.weaponId ?? 0).compareTo(b.weaponId ?? 0);
      return w != 0 ? w : a.type.compareTo(b.type);
    });
}

/// Lembrete discreto, fora da área do documento.
class _GalleryNote extends StatelessWidget {
  const _GalleryNote();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Text(
        LegalTexts.galleryNote,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    );
  }
}

/// Documento sem anexo (ou com arquivo que sumiu ou não abre): mostra os
/// dados que o app tem, em vez de deixar a tela em branco.
class _TextOnlyPage extends StatelessWidget {
  final DocumentModel doc;
  final String reason;
  const _TextOnlyPage({required this.doc, required this.reason});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(DocumentType.fromCode(doc.type).icon, size: 64, color: AppColors.accent),
            const SizedBox(height: 16),
            Text(
              documentTitle(doc),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 22),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              doc.expiryDate != null ? expiryPhraseWithDate(doc.expiryDate!) : 'Sem data de vencimento',
              textAlign: TextAlign.center,
              style: TextStyle(color: doc.expiryStatus.color, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Text(
              reason,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyGallery extends StatelessWidget {
  const _EmptyGallery();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(Icons.badge_outlined, size: 52, color: AppColors.textDisabled),
          SizedBox(height: 12),
          Text(
            'Nenhum documento cadastrado',
            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 4),
          Text(
            'Cadastre o CR, o CRAF e as guias na tela inicial para vê-los aqui em tela cheia.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
