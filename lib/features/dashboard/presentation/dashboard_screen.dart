import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/document_card.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../../backup/presentation/providers/backup_provider.dart';
import '../../documents/presentation/add_document_screen.dart';
import '../../documents/presentation/providers/document_provider.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../sponsors/presentation/sponsor_banner.dart';
import '../../weapons/presentation/add_weapon_screen.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';
import 'widgets/app_drawer.dart';
import 'widgets/expiry_alerts.dart';
import 'widgets/home_cards.dart';
import 'widgets/weapon_grid.dart';

/// Tela inicial, por ordem de importância: o que está vencendo, o acesso
/// rápido aos documentos, os documentos pessoais (CR), as armas e, só depois
/// do conteúdo da pessoa, a publicidade.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weapons = ref.watch(weaponsProvider);
    final documents = ref.watch(generalDocumentsProvider);
    final hasWeapons = weapons.valueOrNull?.isNotEmpty ?? false;
    final hasDocuments = documents.valueOrNull?.isNotEmpty ?? false;
    final firstUse = weapons.hasValue && documents.hasValue && !hasWeapons && !hasDocuments;

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surfaceCard,
        onRefresh: () async {
          ref.invalidate(weaponsProvider);
          ref.invalidate(weaponDocumentsProvider);
          ref.invalidate(generalDocumentsProvider);
          ref.invalidate(expiringSoonProvider);
          ref.invalidate(backupStatusProvider);
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildAppBar(context),
            SliverPadding(
              padding: responsivePadding(context, horizontal: 16, top: 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const ExpiryAlerts(),
                    if (firstUse) const WelcomeCard(),
                    if (hasWeapons || hasDocuments) const GalleryShortcut(),
                    const BackupReminder(),
                    SectionHeader(
                      title: 'Documentos Pessoais',
                      addSemantics: 'Adicionar documento pessoal',
                      onAdd: hasDocuments ? () => _open(context, const AddDocumentScreen()) : null,
                    ),
                    const SizedBox(height: 8),
                    _buildDocuments(context, ref),
                    const SizedBox(height: 16),
                    SectionHeader(
                      title: 'Minhas Armas',
                      addSemantics: 'Adicionar arma',
                      onAdd: hasWeapons ? () => _open(context, const AddWeaponScreen()) : null,
                    ),
                    const SizedBox(height: 8),
                    _buildWeapons(context, ref),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            // O próprio banner só conta a exibição quando aparece na tela.
            const SliverToBoxAdapter(child: ResponsiveBody(child: SponsorBanner())),
            SliverToBoxAdapter(child: SizedBox(height: 40 + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      // Fixo: o nome do app fica sempre visível ao rolar a tela.
      pinned: true,
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.textPrimary,
      toolbarHeight: 64,
      centerTitle: false,
      titleSpacing: 4,
      title: Row(
        children: [
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset('assets/icons/app_icon.png', width: 34, height: 34),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              AppConstants.appName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.textPrimary, fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      flexibleSpace: const DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.primaryGradient),
        child: SizedBox.expand(),
      ),
      actions: [
        IconButton(
          tooltip: 'Configurações',
          icon: const Icon(Icons.settings_outlined, color: AppColors.textPrimary),
          onPressed: () => _open(context, const SettingsScreen()),
        ),
      ],
    );
  }

  static const _loading = Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
  );

  Widget _buildDocuments(BuildContext context, WidgetRef ref) {
    return ref.watch(generalDocumentsProvider).when(
          loading: () => _loading,
          error: (_, _) => ErrorNotice(
            message: 'Não foi possível carregar seus documentos.',
            onRetry: () => ref.invalidate(generalDocumentsProvider),
          ),
          data: (docs) => docs.isEmpty
              ? EmptyCard(
                  icon: Icons.badge_outlined,
                  title: 'Nenhum documento pessoal',
                  message: 'Guarde aqui o CR, o RG ou a CNH e a carteirinha do clube.',
                  actionLabel: 'Adicionar meu CR',
                  onAction: () => _open(context, const AddDocumentScreen()),
                )
              : Column(
                  children: [
                    for (final doc in docs)
                      DocumentCard(
                        key: ValueKey(doc.id),
                        doc: doc,
                        onDelete: () => ref.read(generalDocumentsProvider.notifier).remove(doc.id!),
                      ),
                  ],
                ),
        );
  }

  Widget _buildWeapons(BuildContext context, WidgetRef ref) {
    return ref.watch(weaponsProvider).when(
          loading: () => _loading,
          error: (_, _) => ErrorNotice(
            message: 'Não foi possível carregar suas armas.',
            onRetry: () => ref.invalidate(weaponsProvider),
          ),
          data: (weapons) => weapons.isEmpty
              ? EmptyCard(
                  icon: Icons.inventory_2_outlined,
                  title: 'Nenhuma arma cadastrada',
                  message: 'Cadastre a arma para guardar o CRAF e as guias de tráfego dela.',
                  actionLabel: 'Cadastrar arma',
                  onAction: () => _open(context, const AddWeaponScreen()),
                )
              : WeaponGrid(weapons: weapons),
        );
  }
}
