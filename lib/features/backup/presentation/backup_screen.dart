import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/file_storage.dart';
import '../../../core/utils/share_origin.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/notification_prompt.dart';
import '../../../shared/widgets/responsive_body.dart';
import '../data/backup_service.dart';
import '../data/backup_status_service.dart';
import 'backup_password_dialog.dart';
import 'providers/backup_provider.dart';

enum _Destination { folder, share }

/// Criar, guardar, conferir e restaurar o backup, com o passo a passo de
/// trocar de celular e de desinstalar.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  /// O seletor "salvar em" do sistema recebe o arquivo inteiro pela memória;
  /// acima disso, só o menu de compartilhar, que lê do disco.
  static const _maxFolderBytes = 80 * 1024 * 1024;

  String? _busy;
  (int, int)? _progress;

  void _setBusy(String? label) {
    if (!mounted) return;
    setState(() {
      _busy = label;
      _progress = null;
    });
  }

  void _onProgress(int done, int total) {
    if (mounted) setState(() => _progress = (done, total));
  }

  Future<void> _showInfo(String title, String message) => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          backgroundColor: AppColors.surfaceCard,
          title: Text(title, style: const TextStyle(color: AppColors.textPrimary)),
          content: Text(message, style: const TextStyle(color: AppColors.textSecondary)),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendi'))],
        ),
      );

  // ---------- Criar ----------

  Future<void> _create() async {
    final password = await askBackupPassword(context, isNew: true);
    if (password == null || !mounted) return;

    _setBusy('Criando e conferindo o backup...');
    BackupFile? backup;
    try {
      backup = await BackupService.instance.create(password, onProgress: _onProgress);
      _setBusy(null);
      if (!mounted) return;
      if (backup.missingAttachments > 0) {
        await _showInfo(
          'Faltou anexo',
          'O backup foi criado, mas ${_count(backup.missingAttachments, 'anexo não foi encontrado', 'anexos não foram encontrados')} '
              'neste celular e não entrou na cópia. Os dados digitados entraram. Confira seus '
              'documentos e anexe de novo o que estiver sem foto.',
        );
        if (!mounted) return;
      }
      await _store(backup);
    } on BackupException catch (e) {
      if (mounted) await _showInfo('Backup não criado', e.message);
    } finally {
      _setBusy(null);
      if (backup != null) await BackupService.instance.discard(backup);
    }
  }

  Future<void> _store(BackupFile backup) async {
    final fitsFolder = await backup.file.length() <= _maxFolderBytes;
    if (!mounted) return;
    final destination = await showModalBottomSheet<_Destination>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Text(
                  'Backup criado. Agora guarde o arquivo fora deste celular',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              if (fitsFolder)
                ListTile(
                  leading: const Icon(Icons.folder_outlined, color: AppColors.accent),
                  title: const Text('Salvar em uma pasta'),
                  subtitle: Text(Platform.isIOS
                      ? 'Escolha o iCloud Drive ou outro local do app Arquivos'
                      : 'Escolha o Google Drive ou outro local que o celular mostrar'),
                  onTap: () => Navigator.pop(ctx, _Destination.folder),
                ),
              ListTile(
                leading: const Icon(Icons.share_rounded, color: AppColors.accent),
                title: const Text('Enviar para outro app'),
                subtitle: const Text('Google Drive, e-mail, WhatsApp, computador...'),
                onTap: () => Navigator.pop(ctx, _Destination.share),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;

    var saved = false;
    try {
      saved = switch (destination) {
        _Destination.folder => await _saveToFolder(backup.file),
        _Destination.share => await _shareFile(backup.file),
        null => false,
      };
    } catch (e) {
      debugPrint('Falha ao guardar o backup: $e');
      if (mounted) {
        await _showInfo(
          'Não foi possível guardar',
          'O celular não conseguiu salvar o arquivo nesse local. Crie o backup de novo e escolha '
              'a outra opção de destino.',
        );
      }
      return;
    }
    if (!saved) {
      if (mounted) showMessage(context, 'Backup não guardado. Crie de novo quando quiser.');
      return;
    }
    await BackupService.instance.markSaved(backup);
    if (!mounted) return;
    await _showInfo(
      'Backup guardado',
      'Arquivo: ${p.basename(backup.file.path)}\n\n'
          'Se ficou numa pasta deste celular, mande também uma cópia para fora dele. '
          'E lembre: sem a senha, o arquivo não abre.',
    );
  }

  /// `true` só se a pessoa concluiu o salvamento no seletor do sistema.
  Future<bool> _saveToFolder(File file) async {
    final name = p.basename(file.path);
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Salvar backup',
        fileName: name,
        bytes: await file.readAsBytes(),
      );
      return path != null;
    } finally {
      // No iPhone o seletor deixa uma cópia na pasta interna do app.
      if (Platform.isIOS) {
        final docs = await getApplicationDocumentsDirectory();
        await FileStorage.deleteFile(p.join(docs.path, name));
      }
    }
  }

  /// O sistema só informa que outro app foi escolhido, não que o envio deu
  /// certo; por isso a pessoa confirma.
  Future<bool> _shareFile(File file) async {
    final result = await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/octet-stream')],
      subject: 'Backup do Carteira do CAC',
      sharePositionOrigin: shareOrigin(context),
    );
    if (result.status == ShareResultStatus.dismissed || !mounted) return false;
    return confirmDialog(
      context,
      title: 'O arquivo chegou ao destino?',
      message: 'Confirme só depois de ver o arquivo no Drive, no e-mail ou onde você o guardou.',
      confirmLabel: 'Sim, está guardado',
      cancelLabel: 'Não',
    );
  }

  // ---------- Abrir arquivo ----------

  /// Escolhe o arquivo, pede a senha, decifra e confere. Não muda nada.
  Future<PreparedRestore?> _open() async {
    final FilePickerResult? picked;
    try {
      picked = await FilePicker.platform.pickFiles();
    } catch (e) {
      debugPrint('Falha no seletor de arquivos: $e');
      if (mounted) await _showInfo('Arquivo não aberto', 'Não foi possível abrir o arquivo escolhido.');
      return null;
    }
    final path = picked?.files.single.path;
    if (path == null) return null;
    try {
      final file = File(path);
      await BackupService.instance.checkFile(file);
      if (!mounted) return null;
      final password = await askBackupPassword(context, isNew: false);
      if (password == null || !mounted) return null;
      _setBusy('Abrindo e conferindo o backup...');
      return await BackupService.instance.prepareRestore(file, password, onProgress: _onProgress);
    } on BackupException catch (e) {
      _setBusy(null);
      if (mounted) await _showInfo('Backup não aberto', e.message);
      return null;
    } finally {
      _setBusy(null);
      // Cópia que o seletor fez no cache; a original fica onde estava.
      unawaited(FilePicker.platform.clearTemporaryFiles().then((_) {}, onError: (_) {}));
    }
  }

  String _describe(PreparedRestore restore) {
    final created = restore.content.createdAt;
    final missing = restore.content.missingFiles;
    return [
      if (created != null) 'Feito em ${_formatDate(created)}.',
      'Contém ${_count(restore.weapons, 'arma', 'armas')}, '
          '${_count(restore.documents, 'documento', 'documentos')} e '
          '${_count(restore.content.fileCount, 'anexo', 'anexos')}.',
      if (missing > 0)
        'Atenção: ${_count(missing, 'anexo não está', 'anexos não estão')} neste arquivo. '
            'O registro volta, mas sem a foto ou o PDF.',
    ].join('\n\n');
  }

  Future<void> _verify() async {
    final restore = await _open();
    if (restore == null) return;
    final description = _describe(restore);
    await BackupService.instance.cancelRestore(restore);
    if (mounted) {
      await _showInfo('Este backup está bom', '$description\n\nNada foi alterado no seu acervo.');
    }
  }

  Future<void> _restore() async {
    final restore = await _open();
    if (restore == null) return;
    if (!mounted) return BackupService.instance.cancelRestore(restore);

    // Na dúvida sobre o que há no aparelho, trata como se houvesse dados.
    var hasData = true;
    try {
      hasData = (await BackupStatusService.instance.status()).hasData;
    } catch (e) {
      debugPrint('Falha ao consultar os dados atuais: $e');
    }
    if (!mounted) return BackupService.instance.cancelRestore(restore);
    final confirmed = await confirmDialog(
      context,
      title: hasData ? 'Substituir tudo?' : 'Restaurar este backup?',
      message: hasData
          ? '${_describe(restore)}\n\nTUDO o que está no app agora será apagado e trocado por este '
              'backup. Não dá para desfazer.'
          : _describe(restore),
      confirmLabel: hasData ? 'Apagar e substituir' : 'Restaurar',
      destructive: hasData,
    );
    if (!confirmed) return BackupService.instance.cancelRestore(restore);

    _setBusy('Restaurando...');
    try {
      await BackupService.instance.commitRestore(restore);
      _setBusy(null);
      if (!mounted) return;
      refreshAllData(ref);
      await _showInfo('Backup restaurado', 'Seu acervo está de volta neste celular.');
      if (mounted && restore.documents > 0) await askNotificationPermissionOnce(context);
    } on BackupException catch (e) {
      _setBusy(null);
      if (mounted) await _showInfo('Backup não restaurado', e.message);
    } finally {
      _setBusy(null);
    }
  }

  static String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

  static String _formatDate(DateTime date) => DateFormat("dd/MM/yyyy 'às' HH:mm").format(date);

  // ---------- Tela ----------

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(backupStatusProvider).valueOrNull;
    return PopScope(
      canPop: _busy == null,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Backup'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: _busy != null ? _buildBusy() : _buildContent(status),
      ),
    );
  }

  Widget _buildBusy() {
    final progress = _progress;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: AppColors.accent,
              value: progress == null || progress.$2 == 0 ? null : progress.$1 / progress.$2,
            ),
            const SizedBox(height: 20),
            Text(
              _busy!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              progress == null
                  ? 'Mantenha o app aberto.'
                  : 'Anexo ${progress.$1} de ${progress.$2}. Mantenha o app aberto.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BackupStatus? status) {
    const gap = SizedBox(height: 12);
    return ListView(
      padding: responsivePadding(context, horizontal: 16, top: 16, bottom: 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        _StatusCard(status: status),
        gap,
        const AppCard(
          borderColor: AppColors.statusWarning,
          child: Text(
            'Desinstalar o app apaga tudo deste celular. Seus dados não vão para nenhum servidor '
            'nosso: sem o arquivo de backup, ou sem a senha dele, não há como recuperar.',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 14, height: 1.4),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _create,
          icon: const Icon(Icons.save_alt_rounded, size: 20),
          label: const Text('Criar backup'),
        ),
        gap,
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _restore,
          icon: const Icon(Icons.settings_backup_restore_rounded, size: 20),
          label: const Text('Restaurar backup'),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
          onPressed: _verify,
          icon: const Icon(Icons.fact_check_outlined, size: 20),
          label: const Text('Conferir um arquivo sem restaurar'),
        ),
        gap,
        const _Steps(
          icon: Icons.phonelink_setup_rounded,
          title: 'Vou trocar de celular',
          steps: [
            'No celular antigo, toque em Criar backup e escolha uma senha.',
            'Guarde o arquivo no Google Drive, no iCloud Drive, no e-mail ou no computador.',
            'No celular novo, instale o Carteira do CAC e abra esta tela.',
            'Toque em Restaurar backup, escolha o arquivo e digite a senha.',
            'Confira armas, documentos e fotos no celular novo. Só depois apague o antigo.',
          ],
          note: 'Funciona de Android para iPhone e de iPhone para Android. Entre os dois, use o '
              'Google Drive ou o e-mail, que abrem nos dois celulares. O PIN do app não vai no '
              'backup: crie outro no celular novo.',
        ),
        gap,
        const _Steps(
          icon: Icons.delete_sweep_outlined,
          title: 'Vou desinstalar o app',
          steps: [
            'Antes de desinstalar, toque em Criar backup.',
            'Guarde o arquivo fora do app e anote a senha.',
            'Use "Conferir um arquivo sem restaurar" para ter certeza de que ele abre.',
            'Agora pode desinstalar. Se voltar, instale o app e toque em Restaurar backup.',
          ],
        ),
        gap,
        const _Steps(
          icon: Icons.lock_outline_rounded,
          title: 'O que vai no arquivo',
          steps: [
            'Tudo o que você cadastrou: armas, documentos, datas e frequências.',
            'Todas as fotos e PDFs anexados.',
            'Tudo cifrado com a sua senha antes de sair do app.',
          ],
          note: 'Faça um novo backup sempre que cadastrar ou renovar um documento. O arquivo antigo '
              'não se atualiza sozinho.',
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  final BackupStatus? status;
  const _StatusCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    if (status == null) return const SizedBox.shrink();
    final last = status.lastBackupAt;
    final upToDate = last != null && !status.hasChangesSinceBackup;
    final (icon, color, detail) = switch ((status.hasData, upToDate)) {
      (_, true) => (Icons.verified_outlined, AppColors.statusOk, 'Nada mudou desde então.'),
      (true, _) when last == null => (
          Icons.warning_amber_rounded,
          AppColors.statusUrgent,
          'O que você cadastrou só existe neste celular.'
        ),
      (true, _) => (
          Icons.warning_amber_rounded,
          AppColors.statusWarning,
          'Há mudanças que ainda não estão no backup.'
        ),
      (false, _) => (
          Icons.info_outline_rounded,
          AppColors.textSecondary,
          'Ainda não há nada cadastrado. Se você já usava o app, restaure seu backup.'
        ),
    };
    return AppCard(
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  last == null
                      ? 'Último backup: nunca'
                      : 'Último backup: ${_BackupScreenState._formatDate(last)}',
                  style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(detail, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<String> steps;
  final String? note;

  const _Steps({required this.icon, required this.title, required this.steps, this.note});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.4);
    return AppCard(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: Icon(icon, color: AppColors.accent),
        title: Text(title,
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, step) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('${i + 1}. $step', style: style),
            ),
          if (note case final note?) Text(note, style: style.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}
