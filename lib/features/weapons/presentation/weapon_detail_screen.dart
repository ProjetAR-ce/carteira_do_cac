import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../shared/models/weapon.dart';
import '../../../shared/models/document_model.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/document_viewer_screen.dart';
import '../../../shared/widgets/weapon_type_art.dart';
import '../../documents/data/document_share.dart';
import '../../documents/presentation/providers/document_provider.dart';
import '../../documents/presentation/add_document_screen.dart';
import 'add_weapon_screen.dart';
import 'providers/weapon_provider.dart';
import '../../../shared/widgets/responsive_body.dart';

class WeaponDetailScreen extends ConsumerWidget {
  final Weapon weapon;
  const WeaponDetailScreen({super.key, required this.weapon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(weaponDocumentsProvider(weapon.id!));
    final fmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final result = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => AddWeaponScreen(weapon: weapon)),
                  );
                  if (result == true && context.mounted) Navigator.of(context).pop(true);
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _confirmDelete(context, ref),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              title: Text(weapon.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              background: weapon.photoPath != null
                  ? Image.file(File(weapon.photoPath!), fit: BoxFit.cover)
                  : WeaponTypeArt(type: WeaponType.fromString(weapon.type), padding: 48),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: responsivePadding(context, horizontal: 16, top: 16, bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoCard(),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: Text(
                          'Documentos',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _addDocument(context, ref),
                        icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.accent),
                        label: const Text('Adicionar', style: TextStyle(color: AppColors.accent, fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  docsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                    error: (e, _) => Text('Erro: $e', style: const TextStyle(color: AppColors.statusUrgent)),
                    data: (docs) => docs.isEmpty
                        ? _buildEmptyDocs()
                        : Column(
                            children: docs.map((doc) => _buildDocCard(context, ref, doc, fmt)).toList(),
                          ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addDocument(context, ref),
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.textOnAccent,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Novo Documento', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildInfoCard() {
    final type = WeaponType.fromString(weapon.type);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _infoRow(Icons.category_rounded, 'Tipo', type.label),
          _divider(),
          _infoRow(Icons.business_rounded, 'Fabricante', weapon.brand),
          _divider(),
          _infoRow(Icons.my_location_rounded, 'Calibre', weapon.caliber),
          _divider(),
          _infoRow(Icons.tag_rounded, 'Número de série', weapon.serialNumber),
          if (weapon.sigmaNumber != null && weapon.sigmaNumber!.isNotEmpty) ...[
            _divider(),
            _infoRow(Icons.track_changes_rounded, 'Número SIGMA', weapon.sigmaNumber!),
          ],
          if (weapon.notes != null) ...[
            _divider(),
            _infoRow(Icons.notes_rounded, 'Observações', weapon.notes!),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.accent),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textDisabled)),
              Text(value, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _divider() => const Divider(color: AppColors.divider, height: 1);

  Widget _buildDocCard(BuildContext context, WidgetRef ref, DocumentModel doc, DateFormat fmt) {
    final docType = DocumentType.fromCode(doc.type);
    final days = doc.daysUntilExpiry;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: doc.expiryStatus == ExpiryStatus.ok || doc.expiryStatus == ExpiryStatus.noExpiry
              ? AppColors.border
              : doc.expiryStatus.color.withValues(alpha: 0.4),
        ),
      ),
      child: InkWell(
        onTap: () => doc.photoPath != null ? _viewDocument(context, doc) : null,
        onLongPress: () => _confirmDeleteDoc(context, ref, doc),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: doc.expiryStatus.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(docType.icon, color: doc.expiryStatus.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.title, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 3),
                    if (doc.expiryDate != null)
                      Text(
                        'Vence: ${fmt.format(doc.expiryDate!)}${days != null ? ' ($days dias)' : ''}',
                        style: TextStyle(color: doc.expiryStatus.color, fontSize: 12),
                      )
                    else
                      const Text('Sem validade definida', style: TextStyle(color: AppColors.textDisabled, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusBadge(status: doc.expiryStatus, compact: true),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (doc.photoPath != null)
                        IconButton(
                          tooltip: 'Enviar / compartilhar',
                          icon: const Icon(Icons.share_rounded, size: 18, color: AppColors.accent),
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(6),
                          onPressed: () => DocumentShare.share(context, doc, weaponName: weapon.name),
                        ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textDisabled),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        onPressed: () => _editDocument(context, doc),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusUrgent),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        onPressed: () => _confirmDeleteDoc(context, ref, doc),
                      ),
                      if (doc.photoPath == null)
                        const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textDisabled),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyDocs() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.folder_open_rounded, size: 48, color: AppColors.textDisabled),
          const SizedBox(height: 12),
          const Text('Nenhum documento', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('Toque em "Novo Documento" para adicionar', style: TextStyle(color: AppColors.textDisabled, fontSize: 13), textAlign: TextAlign.center),
        ],
      ),
    );
  }

  void _addDocument(BuildContext context, WidgetRef ref) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddDocumentScreen(weaponId: weapon.id!, weaponName: weapon.name),
      ),
    );
  }

  void _viewDocument(BuildContext context, DocumentModel doc) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DocumentViewerScreen(title: doc.title, filePath: doc.photoPath!),
    ));
  }

  void _editDocument(BuildContext context, DocumentModel doc) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddDocumentScreen(
          weaponId: weapon.id!,
          weaponName: weapon.name,
          document: doc,
        ),
      ),
    );
  }

  void _confirmDeleteDoc(BuildContext context, WidgetRef ref, DocumentModel doc) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Excluir documento?', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'O documento "${doc.title}" será removido permanentemente.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusUrgent),
            onPressed: () async {
              await ref.read(weaponDocumentsProvider(weapon.id!).notifier).remove(doc.id!);
              await NotificationService.instance.cancelDocumentAlerts(doc.id!);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Excluir arma?', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'Todos os documentos de "${weapon.name}" também serão removidos.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusUrgent),
            onPressed: () async {
              await ref.read(weaponsProvider.notifier).remove(weapon.id!);
              if (context.mounted) {
                Navigator.pop(context);
                Navigator.pop(context, true);
              }
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
}
