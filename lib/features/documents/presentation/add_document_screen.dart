import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_storage.dart';
import '../../../shared/models/document_model.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/attachment_draft.dart';
import '../../../shared/widgets/document_labels.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/form_widgets.dart';
import '../../../shared/widgets/notification_prompt.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../legal/data/legal_texts.dart';
import 'providers/document_provider.dart';

/// Tela de cadastro/edição de documento.
///
/// Se [weaponId] for informado, o documento fica vinculado a uma arma
/// (ex: CRAF, Guias). Se for nulo, é um documento pessoal do usuário, não
/// preso a nenhuma arma específica (ex: CR).
///
/// O formulário é curto de propósito: anexo + vencimento. O resto dos dados
/// (número, órgão, datas impressas...) já está dentro do próprio documento
/// anexado; o vencimento é o único que o app precisa digitado, porque é dele
/// que saem os avisos antes de vencer.
///
/// Se [document] for informado, a tela abre em modo de edição.
class AddDocumentScreen extends ConsumerStatefulWidget {
  final int? weaponId;
  final String? weaponName;
  final DocumentModel? document;

  const AddDocumentScreen({
    super.key,
    this.weaponId,
    this.weaponName,
    this.document,
  });

  @override
  ConsumerState<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends ConsumerState<AddDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _titleCtrl = TextEditingController(text: widget.document?.title ?? '');
  late final _notesCtrl = TextEditingController(text: widget.document?.notes ?? '');
  late final _attachment = AttachmentDraft(widget.document?.photoPath);
  late final DocumentType _initialType = widget.document != null
      ? DocumentType.fromCode(widget.document!.type)
      : (_isGeneral ? DocumentType.cr : DocumentType.craf);
  late DocumentType _selectedType = _initialType;
  late DateTime? _expiryDate = widget.document?.expiryDate;
  bool _loading = false;
  bool _submitted = false;
  bool _saved = false;

  bool get _isEdit => widget.document != null;
  bool get _isGeneral => widget.weaponId == null;
  bool get _expiryRequired => _selectedType.requiresExpiry;
  bool get _expiryMissing => _expiryRequired && _expiryDate == null;

  bool get _dirty =>
      _attachment.changed ||
      _selectedType != _initialType ||
      _expiryDate != widget.document?.expiryDate ||
      _titleCtrl.text != (widget.document?.title ?? '') ||
      _notesCtrl.text != (widget.document?.notes ?? '');

  List<DocumentType> get _availableTypes {
    final base = DocumentType.forContext(isGeneral: _isGeneral);
    // Documento antigo de um tipo que não é mais oferecido: continua na
    // lista, mesmo depois de a pessoa experimentar outro.
    return base.contains(_initialType) ? base : [_initialType, ...base];
  }

  @override
  void initState() {
    super.initState();
    _titleCtrl.addListener(_onTextChanged);
    _notesCtrl.addListener(_onTextChanged);
  }

  // Atualiza se é preciso confirmar a saída.
  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    if (!_saved) _attachment.discard();
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _editAttachment() async {
    FocusScope.of(context).unfocus();
    final changed = await editAttachment(context, _attachment, allowPdf: true);
    if (changed && mounted) setState(() {});
  }

  Future<void> _pickExpiryDate() async {
    final first = DateTime(2000);
    final last = DateTime(DateTime.now().year + 30, 12, 31);
    var initial = _expiryDate ?? DateTime.now().add(const Duration(days: 365));
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Data de vencimento',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked != null && mounted) setState(() => _expiryDate = picked);
  }

  /// Só "Outro documento" tem nome digitado. Nos demais o tipo já é o nome,
  /// mas um título próprio de versões antigas do app é preservado.
  String get _title {
    if (_selectedType.needsTitle) return _titleCtrl.text.trim();
    final doc = widget.document;
    if (doc != null && _selectedType == _initialType) return documentTitle(doc);
    return _selectedType.fullName;
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState!.validate();
    if (!valid || _expiryMissing) {
      showMessage(context, 'Falta preencher: ${_expiryMissing ? 'data de vencimento' : 'nome do documento'}.');
      return;
    }
    setState(() => _loading = true);

    final notes = _notesCtrl.text.trim();
    final doc = DocumentModel(
      id: widget.document?.id,
      weaponId: widget.weaponId,
      type: _selectedType.code,
      title: _title,
      // Preservada de documentos antigos: o formulário não pergunta mais.
      issueDate: widget.document?.issueDate,
      expiryDate: _expiryDate,
      photoPath: _attachment.current,
      notes: notes.isEmpty ? null : notes,
      createdAt: widget.document?.createdAt ?? DateTime.now(),
    );

    try {
      await _store(doc);
      _saved = true;
      await _attachment.commit();
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        showMessage(context, 'Não foi possível salvar o documento. Verifique se há espaço no celular e tente de novo.');
      }
      return;
    }

    // Os avisos são agendados pelo provider. Daqui em diante o documento já
    // está guardado: uma falha neste pedido não pode parecer que ele se perdeu.
    if (doc.expiryDate != null && mounted) {
      try {
        await askNotificationPermissionOnce(context);
      } catch (_) {
        // Sem a permissão, os vencimentos continuam aparecendo na tela inicial.
      }
    }

    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _store(DocumentModel doc) async {
    if (_isGeneral) {
      final notifier = ref.read(generalDocumentsProvider.notifier);
      await (_isEdit ? notifier.edit(doc) : notifier.add(doc));
    } else {
      final notifier = ref.read(weaponDocumentsProvider(widget.weaponId!).notifier);
      await (_isEdit ? notifier.edit(doc) : notifier.add(doc));
    }
  }

  Future<void> _confirmExit() async {
    if (_loading) return;
    final leave = await confirmDialog(
      context,
      title: 'Sair sem salvar?',
      message: 'O que você mudou nesta tela será perdido.',
      confirmLabel: 'Sair sem salvar',
      cancelLabel: 'Continuar editando',
      destructive: true,
    );
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty && !_loading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(_isEdit ? 'Editar Documento' : 'Adicionar Documento')),
        body: SafeArea(
          top: false,
          child: Form(
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            key: _formKey,
            child: SingleChildScrollView(
              padding: responsivePadding(context, horizontal: 16, top: 16, bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildOwner(),
                  const SizedBox(height: 20),
                  _label('Tipo de documento'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final type in _availableTypes)
                        ChoicePill(
                          label: type.fullName,
                          icon: type.icon,
                          selected: _selectedType == type,
                          onTap: () => setState(() => _selectedType = type),
                        ),
                    ],
                  ),
                  if (_selectedType.needsTitle) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _titleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Nome do documento',
                        hintText: 'Ex: Carteirinha do clube',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Escreva um nome' : null,
                    ),
                  ],
                  const SizedBox(height: 20),
                  _label('Arquivo (PDF ou foto)'),
                  _buildAttachment(),
                  const SizedBox(height: 8),
                  const Text(
                    'Se puder, use o PDF original emitido pelo órgão: fica mais nítido que uma foto.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  PickerField(
                    icon: Icons.event_rounded,
                    label: _expiryRequired ? 'Data de vencimento (obrigatória)' : 'Data de vencimento (opcional)',
                    value: _expiryDate == null ? null : DateFormat('dd/MM/yyyy').format(_expiryDate!),
                    hasError: _submitted && _expiryMissing,
                    onTap: _pickExpiryDate,
                    onClear: _expiryDate == null ? null : () => setState(() => _expiryDate = null),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _submitted && _expiryMissing
                        ? 'Informe o vencimento para o app avisar quando estiver perto.'
                        : 'Use a data impressa no documento.',
                    style: TextStyle(
                      color: _submitted && _expiryMissing ? AppColors.statusUrgent : AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  if (_selectedType == DocumentType.craf) ...[
                    const SizedBox(height: 12),
                    _buildCrafNotice(),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Observações (opcional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                          )
                        : Text(_isEdit ? 'Salvar alterações' : 'Salvar documento'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
      );

  Widget _buildOwner() {
    final name = widget.weaponName;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(_isGeneral ? Icons.badge_rounded : Icons.link_rounded, color: AppColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isGeneral
                  ? 'Documento pessoal, sem vínculo com uma arma'
                  : (name == null ? 'Documento de uma arma' : 'Documento da arma: $name'),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCrafNotice() {
    return AppCard(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            LegalTexts.crafNotice,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _openCrafNotice,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: const Text('Ver no site oficial'),
          ),
        ],
      ),
    );
  }

  Future<void> _openCrafNotice() async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(LegalTexts.crafNoticeUrl), mode: LaunchMode.externalApplication);
    } catch (_) {
      // tratado abaixo, igual a "nenhum navegador disponível"
    }
    if (!opened && mounted) showMessage(context, 'Não foi possível abrir o site agora.');
  }

  Widget _buildAttachment() {
    final path = _attachment.current;
    if (path == null) {
      return AppCard(
        onTap: _editAttachment,
        padding: const EdgeInsets.all(18),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.upload_file_rounded, color: AppColors.accent, size: 24),
            SizedBox(width: 10),
            Flexible(
              child: Text(
                'Anexar PDF ou tirar foto',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      onTap: _editAttachment,
      padding: EdgeInsets.zero,
      borderColor: AppColors.accent.withValues(alpha: 0.6),
      child: Column(
        children: [
          if (FileStorage.isPdf(path))
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.picture_as_pdf_rounded, color: AppColors.accent, size: 28),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text('PDF anexado', style: TextStyle(color: AppColors.textPrimary, fontSize: 15)),
                  ),
                ],
              ),
            )
          else
            Image.file(
              File(path),
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 1200,
              semanticLabel: 'Foto anexada',
              errorBuilder: (_, _, _) => const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Não foi possível abrir a foto anexada. Anexe de novo.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.statusUrgent, fontSize: 14),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.edit_outlined, size: 18, color: AppColors.accent),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Trocar ou remover anexo',
                    style: TextStyle(color: AppColors.accent, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
