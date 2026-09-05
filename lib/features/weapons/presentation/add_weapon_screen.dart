import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_storage.dart';
import '../../../shared/models/weapon.dart';
import '../../../shared/widgets/weapon_type_art.dart';
import 'providers/weapon_provider.dart';
import '../../../shared/widgets/responsive_body.dart';

class AddWeaponScreen extends ConsumerStatefulWidget {
  final Weapon? weapon;
  const AddWeaponScreen({super.key, this.weapon});

  @override
  ConsumerState<AddWeaponScreen> createState() => _AddWeaponScreenState();
}

class _AddWeaponScreenState extends ConsumerState<AddWeaponScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _brandCtrl;
  late TextEditingController _caliberCtrl;
  late TextEditingController _serialCtrl;
  late TextEditingController _notesCtrl;
  WeaponType _selectedType = WeaponType.pistola;
  String? _photoPath;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final w = widget.weapon;
    _brandCtrl = TextEditingController(text: w?.brand ?? '');
    _caliberCtrl = TextEditingController(text: w?.caliber ?? '');
    _serialCtrl = TextEditingController(text: w?.serialNumber ?? '');
    _notesCtrl = TextEditingController(text: w?.notes ?? '');
    _photoPath = w?.photoPath;
    if (w != null) {
      _selectedType = WeaponType.fromString(w.type);
    }
  }

  @override
  void dispose() {
    _brandCtrl.dispose();
    _caliberCtrl.dispose();
    _serialCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    final persistedPath = await FileStorage.persistFile(file.path);
    final oldPath = _photoPath;
    setState(() => _photoPath = persistedPath);
    if (oldPath != null) await FileStorage.deleteFile(oldPath);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final weapon = Weapon(
      id: widget.weapon?.id,
      // Sem campo de nome próprio no formulário — o título exibido no app
      // usa o Fabricante/Marca/Modelo, que já identifica a arma.
      name: _brandCtrl.text.trim(),
      brand: _brandCtrl.text.trim(),
      caliber: _caliberCtrl.text.trim(),
      serialNumber: _serialCtrl.text.trim(),
      // Sem campo no formulário — o SIGMA já vem anotado no CRAF e é
      // redundante aqui (feedback direto de atiradores testando o app).
      // Preserva o valor se já existia (arma cadastrada numa versão
      // antiga), só não pede/mostra mais pra cadastros novos.
      sigmaNumber: widget.weapon?.sigmaNumber,
      type: _selectedType.name,
      photoPath: _photoPath,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      createdAt: widget.weapon?.createdAt ?? DateTime.now(),
    );

    final notifier = ref.read(weaponsProvider.notifier);
    if (widget.weapon == null) {
      await notifier.add(weapon);
    } else {
      await notifier.updateWeapon(weapon);
    }

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.weapon != null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEdit ? 'Editar Arma' : 'Nova Arma'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: responsivePadding(context, horizontal: 16, top: 16, bottom: 16),
          children: [
            _buildPhotoSection(),
            const SizedBox(height: 24),
            _buildTypeSelector(),
            const SizedBox(height: 16),
            _buildField(_brandCtrl, 'Fabricante / Marca / Modelo', 'Ex: Taurus - PT 838'),
            const SizedBox(height: 12),
            _buildField(_caliberCtrl, 'Calibre', 'Ex: 380 ACP'),
            const SizedBox(height: 12),
            _buildField(_serialCtrl, 'Número de série (opcional)', 'Ex: TGC12345', required: false),
            const SizedBox(height: 12),
            _buildField(_notesCtrl, 'Observações (opcional)', '', required: false, maxLines: 3),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _loading ? null : _save,
              child: _loading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnAccent))
                  : Text(isEdit ? 'Salvar alterações' : 'Cadastrar arma'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return GestureDetector(
      onTap: _showImagePicker,
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.hardEdge,
        child: _photoPath != null
            ? Image.file(File(_photoPath!), fit: BoxFit.cover)
            : Stack(
                fit: StackFit.expand,
                children: [
                  WeaponTypeArt(type: _selectedType),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      color: Colors.black.withValues(alpha: 0.45),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_rounded, size: 16, color: Colors.white),
                          SizedBox(width: 8),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('Imagem padrão do tipo — toque para trocar por foto real',
                                  maxLines: 1,
                                  style: TextStyle(color: Colors.white, fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: AppColors.accent),
              title: const Text('Tirar foto', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () { Navigator.pop(context); _pickImage(ImageSource.camera); },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded, color: AppColors.accent),
              title: const Text('Escolher da galeria', style: TextStyle(color: AppColors.textPrimary)),
              onTap: () { Navigator.pop(context); _pickImage(ImageSource.gallery); },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tipo de arma', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: WeaponType.values.map((type) {
            final selected = _selectedType == type;
            return GestureDetector(
              onTap: () => setState(() => _selectedType = type),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.accent : AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: selected ? AppColors.accent : AppColors.border),
                ),
                child: Text(
                  type.label,
                  style: TextStyle(
                    color: selected ? AppColors.textOnAccent : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildField(
    TextEditingController ctrl,
    String label,
    String hint, {
    bool required = true,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null
          : null,
    );
  }
}
