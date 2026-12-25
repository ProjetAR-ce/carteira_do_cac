import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/weapon.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/attachment_draft.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/form_widgets.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../../shared/widgets/weapon_type_art.dart';
import 'providers/weapon_provider.dart';

class AddWeaponScreen extends ConsumerStatefulWidget {
  final Weapon? weapon;
  const AddWeaponScreen({super.key, this.weapon});

  @override
  ConsumerState<AddWeaponScreen> createState() => _AddWeaponScreenState();
}

class _AddWeaponScreenState extends ConsumerState<AddWeaponScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _brandCtrl = TextEditingController(text: widget.weapon?.brand ?? '');
  late final _caliberCtrl = TextEditingController(text: widget.weapon?.caliber ?? '');
  late final _serialCtrl = TextEditingController(text: widget.weapon?.serialNumber ?? '');
  late final _notesCtrl = TextEditingController(text: widget.weapon?.notes ?? '');
  late final _photo = AttachmentDraft(widget.weapon?.photoPath);
  late final WeaponType _initialType =
      widget.weapon != null ? WeaponType.fromString(widget.weapon!.type) : WeaponType.pistola;
  late WeaponType _selectedType = _initialType;
  bool _loading = false;
  bool _saved = false;

  List<TextEditingController> get _controllers => [_brandCtrl, _caliberCtrl, _serialCtrl, _notesCtrl];

  bool get _dirty {
    final w = widget.weapon;
    return _photo.changed ||
        _selectedType != _initialType ||
        _brandCtrl.text != (w?.brand ?? '') ||
        _caliberCtrl.text != (w?.caliber ?? '') ||
        _serialCtrl.text != (w?.serialNumber ?? '') ||
        _notesCtrl.text != (w?.notes ?? '');
  }

  @override
  void initState() {
    super.initState();
    for (final c in _controllers) {
      c.addListener(_onTextChanged);
    }
  }

  // Atualiza se é preciso confirmar a saída.
  void _onTextChanged() => setState(() {});

  @override
  void dispose() {
    if (!_saved) _photo.discard();
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _editPhoto() async {
    FocusScope.of(context).unfocus();
    final changed = await editAttachment(context, _photo, imageQuality: 85);
    if (changed && mounted) setState(() {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showMessage(context, 'Preencha marca e modelo e o calibre.');
      return;
    }
    setState(() => _loading = true);

    final notes = _notesCtrl.text.trim();
    final weapon = Weapon(
      id: widget.weapon?.id,
      // Sem campo de nome próprio no formulário: o título exibido no app usa
      // o Fabricante/Marca/Modelo, que já identifica a arma.
      name: _brandCtrl.text.trim(),
      brand: _brandCtrl.text.trim(),
      caliber: _caliberCtrl.text.trim(),
      serialNumber: _serialCtrl.text.trim(),
      // Sem campo no formulário: o SIGMA já vem anotado no CRAF. Preserva o
      // valor de armas cadastradas em versões antigas.
      sigmaNumber: widget.weapon?.sigmaNumber,
      type: _selectedType.name,
      photoPath: _photo.current,
      notes: notes.isEmpty ? null : notes,
      createdAt: widget.weapon?.createdAt ?? DateTime.now(),
    );

    try {
      final notifier = ref.read(weaponsProvider.notifier);
      if (widget.weapon == null) {
        await notifier.add(weapon);
      } else {
        await notifier.updateWeapon(weapon);
      }
      _saved = true;
      await _photo.commit();
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        showMessage(context, 'Não foi possível salvar a arma. Verifique se há espaço no celular e tente de novo.');
      }
      return;
    }

    if (mounted) Navigator.of(context).pop(true);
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
    final isEdit = widget.weapon != null;
    return PopScope(
      canPop: !_dirty && !_loading,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(isEdit ? 'Editar Arma' : 'Nova Arma')),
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
                  _buildPhoto(),
                  const SizedBox(height: 20),
                  const Text('Tipo de arma', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final type in WeaponType.values)
                        ChoicePill(
                          label: type.label,
                          selected: _selectedType == type,
                          onTap: () => setState(() => _selectedType = type),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildField(_brandCtrl, 'Marca e modelo', 'Ex: Taurus PT 838'),
                  const SizedBox(height: 12),
                  _buildField(_caliberCtrl, 'Calibre', 'Ex: 380 ACP'),
                  const SizedBox(height: 12),
                  _buildField(_serialCtrl, 'Número de série (opcional)', 'Ex: TGC12345', required: false),
                  const SizedBox(height: 12),
                  _buildField(_notesCtrl, 'Observações (opcional)', null, required: false, maxLines: 3),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _loading ? null : _save,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                          )
                        : Text(isEdit ? 'Salvar alterações' : 'Cadastrar arma'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoto() {
    final path = _photo.current;
    final art = WeaponTypeArt(type: _selectedType);
    return AppCard(
      onTap: _editPhoto,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          SizedBox(
            height: 150,
            width: double.infinity,
            child: path == null
                ? ExcludeSemantics(child: art)
                : Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    cacheWidth: 1200,
                    semanticLabel: 'Foto da arma',
                    errorBuilder: (_, _, _) => art,
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add_a_photo_rounded, size: 18, color: AppColors.accent),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    path == null ? 'Adicionar foto (opcional)' : 'Trocar ou remover foto',
                    style: const TextStyle(color: AppColors.accent, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    TextEditingController ctrl,
    String label,
    String? hint, {
    bool required = true,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(labelText: label, hintText: hint, alignLabelWithHint: maxLines > 1),
      validator: required ? (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null : null,
    );
  }
}
