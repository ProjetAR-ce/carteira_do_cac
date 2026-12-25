import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/feedback.dart';
import '../../../backup/data/backup_status_service.dart';
import '../../../backup/presentation/backup_screen.dart';
import '../../../backup/presentation/providers/backup_provider.dart';
import '../../../gallery/presentation/document_gallery_screen.dart';

void _openBackup(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BackupScreen()));

/// Lembrete de backup: tudo do acervo fica só neste aparelho, então perder ou
/// trocar o celular sem backup é perder os documentos.
class BackupReminder extends ConsumerWidget {
  const BackupReminder({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(backupStatusProvider).valueOrNull;
    if (status == null || !status.shouldRemind) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        color: AppColors.surface,
        borderColor: AppColors.accent.withValues(alpha: 0.6),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.save_alt_rounded, color: AppColors.accent, size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Seu acervo só existe neste celular. Faça um backup.',
                        style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Se o app for desinstalado ou o celular for perdido ou trocado, só o backup '
                        'traz os documentos de volta.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                children: [
                  TextButton(
                    onPressed: () async {
                      try {
                        await BackupStatusService.instance.snooze();
                        ref.invalidate(backupStatusProvider);
                      } catch (_) {
                        if (context.mounted) {
                          showMessage(context, 'Não foi possível adiar o lembrete. Tente de novo.');
                        }
                      }
                    },
                    child: const Text('Lembrar depois'),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                    onPressed: () => _openBackup(context),
                    child: const Text('Fazer backup'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Atalho de um toque para os documentos em tela cheia.
class GalleryShortcut extends StatelessWidget {
  const GalleryShortcut({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.accent,
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DocumentGalleryScreen()),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.photo_library_rounded, color: AppColors.textOnAccent, size: 28),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Galeria de Documentos',
                          style: TextStyle(color: AppColors.textOnAccent, fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                        Text(
                          'Todos em tela cheia, com o CR primeiro',
                          style: TextStyle(color: AppColors.textOnAccent, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppColors.textOnAccent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Primeiro uso: por onde começar e o caminho de quem já tinha o app.
class WelcomeCard extends StatelessWidget {
  const WelcomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    Widget step(String number, String text) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$number.',
                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
              ),
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Comece por aqui',
              style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 17),
            ),
            step('1', 'Adicione seu CR, com o PDF ou a foto e a data de vencimento.'),
            step('2', 'Cadastre suas armas e, dentro de cada uma, o CRAF e as guias.'),
            step('3', 'O app avisa quando algum documento estiver perto de vencer.'),
            const SizedBox(height: 4),
            TextButton.icon(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
              onPressed: () => _openBackup(context),
              icon: const Icon(Icons.restore_rounded, size: 20),
              label: const Text('Já usava o app? Restaurar backup'),
            ),
          ],
        ),
      ),
    );
  }
}
