import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/file_storage.dart';
import '../../../shared/models/document_model.dart';
import 'providers/document_provider.dart';
import '../../../shared/widgets/responsive_body.dart';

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
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DocumentType _selectedType = DocumentType.cr;
  DateTime? _expiryDate;
  String? _photoPath;
  bool _loading = false;
  bool _submitted = false;

  /// Preservada de documentos antigos que já tinham a data preenchida — o
  /// formulário não pergunta mais a emissão, só o vencimento.
  DateTime? _issueDate;

  bool get _isEdit => widget.document != null;
  bool get _isGeneral => widget.weaponId == null;
  bool get _expiryRequired => _selectedType.requiresExpiry;

  List<DocumentType> get _availableTypes {
    final base = DocumentType.forContext(isGeneral: _isGeneral);
    if (_isEdit && !base.contains(_selectedType)) {
      return [_selectedType, ...base];
    }
    return base;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    if (doc != null) {
      _selectedType = DocumentType.fromCode(doc.type);
      _titleCtrl.text = doc.title;
      _issueDate = doc.issueDate;
      _expiryDate = doc.expiryDate;
      _photoPath = doc.photoPath;
      _notesCtrl.text = doc.notes ?? '';
    } else {
      _selectedType = _isGeneral ? DocumentType.cr : DocumentType.craf;
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 90);
    if (file == null) return;
    final persistedPath = await FileStorage.persistFile(file.path);
    final oldPath = _photoPath;
    setState(() => _photoPath = persistedPath);
    if (oldPath != null) await FileStorage.deleteFile(oldPath);
  }

  Future<void> _pickPdf() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    final path = result?.files.single.path;
    if (path == null) return;
    final persistedPath = await FileStorage.persistFile(path);
    final oldPath = _photoPath;
    setState(() => _photoPath = persistedPath);
    if (oldPath != null) await FileStorage.deleteFile(oldPath);
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2040),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accent,
            onPrimary: AppColors.textOnAccent,
            surface: AppColors.surfaceCard,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final expiryMissing = _expiryRequired && _expiryDate == null;
    if (!_formKey.currentState!.validate() || expiryMissing) return;
    setState(() => _loading = true);

    final doc = DocumentModel(
      id: widget.document?.id,
      weaponId: widget.weaponId,
      type: _selectedType.code,
      // Só "Outros" tem nome digitado; nos demais o rótulo do tipo já é o
      // título mostrado nos cards e no compartilhamento.
      title: _selectedType.needsTitle ? _titleCtrl.text.trim() : _selectedType.label,
      issueDate: _issueDate,
      expiryDate: _expiryDate,
      photoPath: _photoPath,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      createdAt: widget.document?.createdAt ?? DateTime.now(),
    );

    DocumentModel saved;
    if (widget.weaponId != null) {
      final notifier = ref.read(weaponDocumentsProvider(widget.weaponId!).notifier);
      if (_isEdit) {
        await notifier.edit(doc);
        saved = doc;
      } else {
        saved = await notifier.add(doc);
      }
    } else {
      final notifier = ref.read(generalDocumentsProvider.notifier);
      if (_isEdit) {
        await notifier.edit(doc);
        saved = doc;
      } else {
        saved = await notifier.add(doc);
      }
    }

    if (_isEdit) {
      await NotificationService.instance.cancelDocumentAlerts(saved.id!);
    }
    if (saved.expiryDate != null) {
      await NotificationService.instance.scheduleDocumentAlerts(saved);
    }

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEdit ? 'Editar Documento' : 'Adicionar Documento'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: responsivePadding(context, horizontal: 16, top: 16, bottom: 16),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    _isGeneral ? Icons.badge_rounded : Icons.link_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _isGeneral
                          ? 'Documento pessoal (não vinculado a uma arma)'
                          : 'Vinculado a: ${widget.weaponName}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text('Tipo de documento', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            _buildTypeGrid(),
            if (_selectedType.needsTitle) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Nome do documento',
                  hintText: 'Ex: Carteirinha do Clube, Filiação, Comprovante...',
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null,
              ),
            ],
            const SizedBox(height: 16),
            const Text('Documento (foto ou PDF)', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            _buildPhotoSection(),
            const SizedBox(height: 16),
            _buildExpiryField(fmt),
            if (_submitted && _expiryRequired && _expiryDate == null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  'Informe o vencimento de ${_selectedType.label} para o app avisar quando estiver perto de vencer.',
                  style: const TextStyle(color: AppColors.statusUrgent, fontSize: 11.5),
                ),
              ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Observações (opcional)'),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnAccent))
                  : Text(_isEdit ? 'Salvar alterações' : 'Salvar documento'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeGrid() {
    final types = _availableTypes;
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      childAspectRatio: 2.2,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: types.map((type) {
        final selected = _selectedType == type;
        return GestureDetector(
          onTap: () => setState(() => _selectedType = type),
          child: Container(
            decoration: BoxDecoration(
              color: selected ? AppColors.accent : AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? AppColors.accent : AppColors.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(type.icon, size: 16, color: selected ? AppColors.textOnAccent : AppColors.textSecondary),
                const SizedBox(height: 2),
                Text(
                  type.shortLabel,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.textOnAccent : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Único campo digitado do formulário: é dele que saem os alertas de
  /// vencimento, então ocupa a linha inteira para não passar despercebido.
  Widget _buildExpiryField(DateFormat fmt) {
    final isError = _submitted && _expiryRequired && _expiryDate == null;
    return GestureDetector(
      onTap: _pickExpiryDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isError ? AppColors.statusUrgent : AppColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.event_rounded, size: 20, color: isError ? AppColors.statusUrgent : AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _expiryRequired ? 'Data de vencimento *' : 'Data de vencimento (opcional)',
                    style: TextStyle(color: isError ? AppColors.statusUrgent : AppColors.textDisabled, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _expiryDate != null ? fmt.format(_expiryDate!) : 'Selecionar',
                    style: TextStyle(
                      color: _expiryDate != null ? AppColors.textPrimary : AppColors.textDisabled,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (_expiryDate != null)
              IconButton(
                tooltip: 'Limpar data',
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textDisabled),
                onPressed: () => setState(() => _expiryDate = null),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    final isPdf = FileStorage.isPdf(_photoPath);
    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        backgroundColor: AppColors.surfaceCard,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: AppColors.accent),
                title: const Text('Fotografar documento', style: TextStyle(color: AppColors.textPrimary)),
                onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: AppColors.accent),
                title: const Text('Escolher da galeria', style: TextStyle(color: AppColors.textPrimary)),
                onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); },
              ),
              ListTile(
                leading: const Icon(Icons.picture_as_pdf_rounded, color: AppColors.accent),
                title: const Text('Anexar PDF dos arquivos', style: TextStyle(color: AppColors.textPrimary)),
                onTap: () { Navigator.pop(context); _pickPdf(); },
              ),
            ],
          ),
        ),
      ),
      child: Container(
        height: _photoPath != null ? 180 : 64,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _photoPath != null ? AppColors.accent.withValues(alpha: 0.5) : AppColors.border),
        ),
        clipBehavior: Clip.hardEdge,
        child: _photoPath == null
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_rounded, color: AppColors.textDisabled, size: 22),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Tirar foto ou anexar o PDF',
                      style: TextStyle(color: AppColors.textDisabled, fontSize: 13),
                    ),
                  ),
                ],
              )
            : isPdf
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.picture_as_pdf_rounded, color: AppColors.accent, size: 28),
                      SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Documento em PDF anexado',
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 13),
                        ),
                      ),
                    ],
                  )
                : Image.file(File(_photoPath!), fit: BoxFit.cover),
      ),
    );
  }
}
