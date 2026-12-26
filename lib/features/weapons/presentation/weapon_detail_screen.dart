import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/weapon.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/document_card.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../../shared/widgets/weapon_type_art.dart';
import '../../documents/presentation/add_document_screen.dart';
import '../../documents/presentation/providers/document_provider.dart';
import 'add_weapon_screen.dart';
import 'providers/weapon_provider.dart';

class WeaponDetailScreen extends ConsumerWidget {
  /// Arma como estava ao abrir a tela. O que aparece vem do provider, para
  /// uma edição refletir na hora.
  final Weapon weapon;
  const WeaponDetailScreen({super.key, required this.weapon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weapon = (ref.watch(weaponsProvider).valueOrNull ?? const <Weapon>[])
            .where((w) => w.id == this.weapon.id)
            .firstOrNull ??
        this.weapon;
    final docs = ref.watch(weaponDocumentsProvider(weapon.id!));
    final hasDocs = docs.valueOrNull?.isNotEmpty ?? false;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(context, ref, weapon),
          SliverPadding(
            padding: responsivePadding(
              context,
              horizontal: 16,
              top: 16,
              bottom: 32 + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInfoCard(weapon),
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'Documentos',
                    addSemantics: 'Adicionar documento da arma',
                    onAdd: hasDocs ? () => _addDocument(context, weapon) : null,
                  ),
                  const SizedBox(height: 8),
                  docs.when(
                    loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                    error: (_, _) => ErrorNotice(
                      message: 'Não foi possível carregar os documentos desta arma.',
                      onRetry: () => ref.invalidate(weaponDocumentsProvider(weapon.id!)),
                    ),
                    data: (list) => list.isEmpty
                        ? EmptyCard(
                            icon: Icons.folder_open_rounded,
                            title: 'Nenhum documento',
                            message: 'Guarde aqui o CRAF e as guias de tráfego desta arma.',
                            actionLabel: 'Adicionar documento',
                            onAction: () => _addDocument(context, weapon),
                          )
                        : Column(
                            children: [
                              for (final doc in list)
                                DocumentCard(
                                  key: ValueKey(doc.id),
                                  doc: doc,
                                  weaponName: weapon.name,
                                  onDelete: () => ref
                                      .read(weaponDocumentsProvider(weapon.id!).notifier)
                                      .remove(doc.id!),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context, WidgetRef ref, Weapon weapon) {
    final art = WeaponTypeArt(type: WeaponType.fromString(weapon.type), padding: 48);
    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.textPrimary,
      actions: [
        IconButton(
          tooltip: 'Editar arma',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => AddWeaponScreen(weapon: weapon)),
          ),
        ),
        IconButton(
          tooltip: 'Excluir arma',
          icon: const Icon(Icons.delete_outline_rounded),
          onPressed: () => _confirmDelete(context, ref, weapon),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        // O desenho sobe junto com a rolagem, sem passar por trás do nome.
        collapseMode: CollapseMode.pin,
        expandedTitleScale: 1.15,
        titlePadding: const EdgeInsets.fromLTRB(56, 0, 56, 14),
        title: Text(
          weapon.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        background: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: weapon.photoPath != null
                  ? Image.file(
                      File(weapon.photoPath!),
                      fit: BoxFit.cover,
                      cacheWidth: 1200,
                      errorBuilder: (_, _, _) => art,
                    )
                  : art,
            ),
            // Título e botões legíveis sobre uma foto clara.
            if (weapon.photoPath != null)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xB30F1829), Color(0x330F1829), Color(0xD90F1829)],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(Weapon weapon) {
    final rows = [
      _infoRow(Icons.category_rounded, 'Tipo', WeaponType.fromString(weapon.type).label),
      _infoRow(Icons.business_rounded, 'Marca e modelo', weapon.brand),
      _infoRow(Icons.straighten_rounded, 'Calibre', weapon.caliber),
      _infoRow(Icons.tag_rounded, 'Número de série', weapon.serialNumber),
      if (weapon.sigmaNumber?.isNotEmpty ?? false)
        _infoRow(Icons.numbers_rounded, 'Número SIGMA', weapon.sigmaNumber!),
      if (weapon.notes?.isNotEmpty ?? false) _infoRow(Icons.notes_rounded, 'Observações', weapon.notes!),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(color: AppColors.divider, height: 1),
            row,
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  Text(
                    value.isEmpty ? 'Não informado' : value,
                    style: TextStyle(
                      fontSize: 15,
                      color: value.isEmpty ? AppColors.textSecondary : AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addDocument(BuildContext context, Weapon weapon) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddDocumentScreen(weaponId: weapon.id!, weaponName: weapon.name),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, Weapon weapon) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Excluir arma?',
      message: '"${weapon.name}" e todos os documentos dela serão apagados deste celular. '
          'Não dá para desfazer.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(weaponsProvider.notifier).remove(weapon.id!);
    } catch (_) {
      if (context.mounted) showMessage(context, 'Não foi possível excluir a arma. Tente de novo.');
      return;
    }
    if (context.mounted) Navigator.of(context).pop(true);
  }
}
