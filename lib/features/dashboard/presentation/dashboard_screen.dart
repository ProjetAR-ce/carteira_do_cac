import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../shared/models/weapon.dart';
import '../../../shared/models/document_model.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/document_viewer_screen.dart';
import '../../../shared/widgets/weapon_type_art.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';
import '../../documents/data/document_share.dart';
import '../../documents/presentation/providers/document_provider.dart';
import '../../weapons/presentation/add_weapon_screen.dart';
import '../../weapons/presentation/weapon_detail_screen.dart';
import '../../documents/presentation/add_document_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../sponsors/presentation/sponsor_banner.dart';
import '../../support/presentation/support_button.dart';
import 'widgets/app_drawer.dart';
import '../../../shared/widgets/responsive_body.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weaponsAsync = ref.watch(weaponsProvider);
    final expiringAsync = ref.watch(expiringSoonProvider);
    final generalDocsAsync = ref.watch(generalDocumentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surfaceCard,
        onRefresh: () async {
          ref.invalidate(weaponsProvider);
          ref.invalidate(expiringSoonProvider);
          ref.invalidate(generalDocumentsProvider);
        },
        child: CustomScrollView(
          slivers: [
            _buildAppBar(context),
            SliverToBoxAdapter(
              child: weaponsAsync.when(
                loading: () => const SizedBox(height: 300, child: Center(child: CircularProgressIndicator(color: AppColors.accent))),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('Erro: $e', style: const TextStyle(color: AppColors.statusUrgent)),
                ),
                data: (weapons) => ResponsiveBody(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      expiringAsync.when(
                        loading: () => const SizedBox(),
                        error: (e, s) => const SizedBox(),
                        data: (docs) => _buildUrgentAlerts(docs, weapons),
                      ),
                      const SponsorBanner(),
                      const SizedBox(height: 24),
                      _buildWeaponsHeader(context),
                      const SizedBox(height: 12),
                      weapons.isEmpty
                          ? _buildEmptyWeapons(context)
                          : _buildWeaponGrid(context, ref, weapons),
                      const SizedBox(height: 24),
                      _buildGeneralDocsHeader(context, ref),
                      const SizedBox(height: 12),
                      generalDocsAsync.when(
                        loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator(color: AppColors.accent))),
                        error: (e, _) => const SizedBox(),
                        data: (docs) => _buildGeneralDocsList(context, ref, docs),
                      ),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      // pinned: título "Carteira CAC" fica sempre visível ao rolar a tela,
      // em vez de desaparecer — pedido de usuário para saber sempre em que
      // tela está.
      pinned: true,
      backgroundColor: AppColors.primary,
      expandedHeight: 90,
      flexibleSpace: FlexibleSpaceBar(
        // left:56 libera o espaço do botão do menu lateral (o Scaffold já
        // insere esse botão automaticamente por existir um Drawer) — sem
        // isso ele fica por cima do ícone/nome do app.
        titlePadding: const EdgeInsets.only(left: 56, bottom: 12),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/icons/app_icon.png', width: 32, height: 32),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Carteira CAC',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        background: Container(decoration: const BoxDecoration(gradient: AppColors.primaryGradient)),
      ),
      actions: [
        const SupportButton(),
        IconButton(
          icon: const Icon(Icons.settings_outlined, color: AppColors.textPrimary),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
      ],
    );
  }

  /// Mini-banners vermelhos para documentos vencendo em até 7 dias (ou já
  /// vencidos) — pensados para chamar atenção sem depender dos cards de
  /// resumo ambíguos que os testadores reportaram como confusos.
  Widget _buildUrgentAlerts(List<DocumentModel> docs, List<Weapon> weapons) {
    final weaponNames = {for (final w in weapons) w.id: w.name};
    final urgent = docs.where((d) {
      final days = d.daysUntilExpiry;
      return days != null && days <= 7;
    }).toList();
    if (urgent.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: urgent.map((doc) {
          final docType = DocumentType.fromCode(doc.type);
          final owner = doc.weaponId != null ? weaponNames[doc.weaponId] : null;
          final subject = owner != null ? '${docType.label} da sua $owner' : 'Seu ${docType.label}';
          final days = doc.daysUntilExpiry!;
          final when = days < 0
              ? 'venceu há ${-days} dia${-days == 1 ? '' : 's'}'
              : days == 0
                  ? 'vence hoje'
                  : 'vence em $days dia${days == 1 ? '' : 's'}';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.statusUrgent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.statusUrgent.withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.warning_rounded, color: AppColors.statusUrgent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$subject $when. ',
                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        const TextSpan(
                          text: 'Entre em contato com o seu despachante para resolver essa pendência.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ).animate().fadeIn(duration: 400.ms),
    );
  }

  /// Cabeçalho de "Minhas Armas" com botão "Adicionar" ao lado do título,
  /// no mesmo padrão do cabeçalho de "Documentos Pessoais" — substitui o
  /// botão flutuante amarelo que ficava fixo embaixo da tela.
  Widget _buildWeaponsHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Flexible(
            child: Text(
              'Minhas Armas',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddWeaponScreen()),
            ),
            icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.accent),
            label: const Text('Adicionar', style: TextStyle(color: AppColors.accent, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  /// Grid de cards quadrados — pensado para acesso rápido (ex: numa
  /// abordagem), igual carteira digital do Google Wallet: tudo visível
  /// de uma vez, sem precisar rolar na horizontal.
  Widget _buildWeaponGrid(BuildContext context, WidgetRef ref, List<Weapon> weapons) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: weapons.length,
        // Colunas pelo espaço disponível: no celular dá as mesmas 2 de
        // sempre; em tela larga vira 3 ou 4 em vez de esticar os cards.
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 190,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.92,
        ),
        itemBuilder: (_, i) => _WeaponCard(weapon: weapons[i])
            .animate(delay: (i * 60).ms)
            .fadeIn(duration: 300.ms)
            .scaleXY(begin: 0.95, end: 1),
      ),
    );
  }

  Widget _buildEmptyWeapons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(Icons.security_rounded, size: 52, color: AppColors.textDisabled),
            const SizedBox(height: 12),
            const Text('Nenhuma arma cadastrada', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 15)),
            const SizedBox(height: 4),
            const Text('Toque em "Adicionar" para começar', style: TextStyle(color: AppColors.textDisabled, fontSize: 13), textAlign: TextAlign.center),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms),
    );
  }

  Widget _buildGeneralDocsHeader(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Flexible(
            child: Text(
              'Documentos Pessoais',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
          TextButton.icon(
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddDocumentScreen()),
              );
              ref.invalidate(generalDocumentsProvider);
            },
            icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.accent),
            label: const Text('Adicionar', style: TextStyle(color: AppColors.accent, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralDocsList(BuildContext context, WidgetRef ref, List<DocumentModel> docs) {
    if (docs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: const Row(
            children: [
              Icon(Icons.badge_outlined, color: AppColors.textDisabled, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Cadastre seu CR e outros documentos pessoais aqui',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: docs.map((doc) => _GeneralDocCard(doc: doc)).toList(),
      ),
    );
  }

}

/// Card quadrado de arma no estilo "carteira digital" (Google Wallet):
/// foto/ícone em destaque, nome, calibre e status de vencimento — tudo
/// visível de imediato para consulta rápida.
class _WeaponCard extends ConsumerWidget {
  final Weapon weapon;
  const _WeaponCard({required this.weapon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(weaponDocumentsProvider(weapon.id!));
    final docs = docsAsync.valueOrNull ?? [];
    final worstStatus = _worstStatus(docs);

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => WeaponDetailScreen(weapon: weapon)),
        );
        if (result == true) {
          ref.invalidate(weaponsProvider);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: worstStatus == ExpiryStatus.ok || worstStatus == ExpiryStatus.noExpiry
                ? AppColors.border
                : worstStatus.color.withValues(alpha: 0.5),
            width: worstStatus == ExpiryStatus.ok || worstStatus == ExpiryStatus.noExpiry ? 1 : 1.5,
          ),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: weapon.photoPath != null
                  ? Image.file(File(weapon.photoPath!), fit: BoxFit.cover, width: double.infinity)
                  : WeaponTypeArt(type: WeaponType.fromString(weapon.type), padding: 16),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(weapon.name, style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(weapon.caliber, style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${docs.length} doc${docs.length != 1 ? 's' : ''}', style: const TextStyle(color: AppColors.textDisabled, fontSize: 10)),
                        StatusBadge(status: worstStatus, compact: true),
                      ],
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

  ExpiryStatus _worstStatus(List<DocumentModel> docs) {
    if (docs.isEmpty) return ExpiryStatus.noExpiry;
    final statuses = docs.map((d) => d.expiryStatus).toList();
    if (statuses.contains(ExpiryStatus.expired)) return ExpiryStatus.expired;
    if (statuses.contains(ExpiryStatus.urgent)) return ExpiryStatus.urgent;
    if (statuses.contains(ExpiryStatus.alert)) return ExpiryStatus.alert;
    if (statuses.contains(ExpiryStatus.warning)) return ExpiryStatus.warning;
    return ExpiryStatus.ok;
  }
}

/// Card de documento pessoal (ex: CR) exibido no dashboard, fora do
/// contexto de uma arma específica. Toque abre a foto, ícone de lápis
/// edita, toque longo exclui.
class _GeneralDocCard extends ConsumerWidget {
  final DocumentModel doc;
  const _GeneralDocCard({required this.doc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docType = DocumentType.fromCode(doc.type);
    final fmt = DateFormat('dd/MM/yyyy');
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
        onTap: doc.photoPath != null ? () => _viewDocument(context) : null,
        onLongPress: () => _confirmDelete(context, ref),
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
                          onPressed: () => DocumentShare.share(context, doc),
                        ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textDisabled),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        onPressed: () => _editDocument(context, ref),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.statusUrgent),
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        onPressed: () => _confirmDelete(context, ref),
                      ),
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

  void _viewDocument(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => DocumentViewerScreen(title: doc.title, filePath: doc.photoPath!),
    ));
  }

  void _editDocument(BuildContext context, WidgetRef ref) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AddDocumentScreen(document: doc)),
    );
    ref.invalidate(generalDocumentsProvider);
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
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
              await ref.read(generalDocumentsProvider.notifier).remove(doc.id!);
              await NotificationService.instance.cancelDocumentAlerts(doc.id!);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
  }
}
