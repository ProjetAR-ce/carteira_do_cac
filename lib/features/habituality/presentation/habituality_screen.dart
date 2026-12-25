import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/share_origin.dart';
import '../../../shared/models/habituality_entry.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';
import '../data/habituality_pdf.dart';
import 'providers/habituality_provider.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/form_widgets.dart';
import '../../../shared/widgets/responsive_body.dart';

/// Lembrete de frequências: registro pessoal e simples de idas ao clube
/// (data, hora, clube, arma usada), com exportação em PDF.
///
/// De propósito NÃO tenta ser o comprovante de habitualidade: esse é emitido
/// pela entidade de tiro. Isso evita confundir o atirador sobre o que vale
/// legalmente (retorno de atiradores testando o app).
class HabitualityScreen extends ConsumerStatefulWidget {
  const HabitualityScreen({super.key});

  @override
  ConsumerState<HabitualityScreen> createState() => _HabitualityScreenState();
}

class _HabitualityScreenState extends ConsumerState<HabitualityScreen> {
  int _year = DateTime.now().year;
  bool _exporting = false;

  Future<void> _exportPdf(List<HabitualityEntry> entries) async {
    if (entries.isEmpty) {
      showMessage(context, 'Nenhum registro neste ano para gerar o relatório.');
      return;
    }
    setState(() => _exporting = true);
    try {
      final origin = shareOrigin(context);
      final file = await HabitualityPdf.generate(year: _year, entries: entries);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Lembrete de frequências $_year - Carteira do CAC',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (mounted) showMessage(context, 'Não foi possível gerar o PDF. Tente de novo.');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final yearsAsync = ref.watch(habitualityYearsProvider);
    final entriesAsync = ref.watch(habitualityProvider(_year));
    final entries = entriesAsync.valueOrNull ?? [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Lembrete de Frequências'),
        actions: [
          IconButton(
            tooltip: 'Exportar PDF',
            icon: _exporting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
                : const Icon(Icons.picture_as_pdf_outlined),
            onPressed: _exporting ? null : () => _exportPdf(entries),
          ),
        ],
      ),
      body: ResponsiveBody(
        child: Column(
          children: [
            _buildYearChips(yearsAsync.valueOrNull ?? [_year]),
            Expanded(
              child: entriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                error: (_, _) => Center(
                  child: ErrorNotice(
                    message: 'Não foi possível carregar seus registros.',
                    onRetry: () => ref.invalidate(habitualityProvider(_year)),
                  ),
                ),
                data: (list) => list.isEmpty ? _buildEmpty() : _buildList(list),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context),
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.textOnAccent,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Registrar', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildYearChips(List<int> years) {
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Row(
          children: [
            for (final y in years)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoicePill(
                  label: '$y',
                  selected: y == _year,
                  onTap: () => setState(() => _year = y),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// O que este registro é e o que não é. Fica sempre à vista porque confundir
  /// os dois pode custar a renovação do CR.
  Widget _buildNotice() {
    return const Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: AppCard(
        color: AppColors.surface,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: AppColors.accent, size: 20),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Este é o seu controle pessoal. O comprovante de habitualidade é emitido pelo seu '
                'clube ou entidade de tiro.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      child: Column(
        children: [
          _buildNotice(),
          const SizedBox(height: 32),
          const Icon(Icons.event_note_rounded, size: 52, color: AppColors.textDisabled),
          const SizedBox(height: 12),
          const Text(
            'Nenhum registro neste ano',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'Toque em "Registrar" a cada ida ao clube e anote data, hora, clube e arma usada.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<HabitualityEntry> entries) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final timeFmt = DateFormat('HH:mm');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: entries.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNotice(),
              Text(
                // Só o total de idas ao clube. Somar disparos de calibres
                // diferentes num número só não significaria nada.
                entries.length == 1 ? '1 registro em $_year' : '${entries.length} registros em $_year',
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
            ],
          );
        }
        final e = entries[i - 1];
        final weapon = e.caliber?.isNotEmpty ?? false ? ' · ${e.caliber}' : '';
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
            onLongPress: () => _confirmDelete(e),
            child: Row(
              children: [
                const Icon(Icons.event_note_rounded, color: AppColors.accent, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.club,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${dateFmt.format(e.date)} · ${timeFmt.format(e.date)}$weapon',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Excluir registro',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.statusUrgent),
                  onPressed: () => _confirmDelete(e),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(HabitualityEntry e) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Excluir registro?',
      message: 'O registro de ${DateFormat('dd/MM/yyyy').format(e.date)} em ${e.club} será apagado.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(habitualityProvider(e.date.year).notifier).remove(e.id!);
    } catch (_) {
      if (mounted) showMessage(context, 'Não foi possível excluir o registro. Tente de novo.');
    }
  }

  void _showAddSheet(BuildContext context) {
    final entries = ref.read(habitualityProvider(_year)).valueOrNull ?? [];
    final weapons = ref.read(weaponsProvider).valueOrNull ?? [];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddHabitualitySheet(
        lastClub: entries.isNotEmpty ? entries.first.club : '',
        weaponSuggestions: weapons.map((w) => '${w.brand} (${w.caliber})').toList(),
        onSave: (entry) async {
          await ref.read(habitualityProvider(entry.date.year).notifier).add(entry);
          if (entry.date.year != _year && mounted) {
            setState(() => _year = entry.date.year);
          }
        },
      ),
    );
  }
}

class _AddHabitualitySheet extends StatefulWidget {
  final String lastClub;
  final List<String> weaponSuggestions;
  final Future<void> Function(HabitualityEntry entry) onSave;

  const _AddHabitualitySheet({
    required this.lastClub,
    required this.weaponSuggestions,
    required this.onSave,
  });

  @override
  State<_AddHabitualitySheet> createState() => _AddHabitualitySheetState();
}

class _AddHabitualitySheetState extends State<_AddHabitualitySheet> {
  final _formKey = GlobalKey<FormState>();
  late final _clubCtrl = TextEditingController(text: widget.lastClub);
  final _weaponCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();
  bool _saving = false;

  /// Dentro da folha: um aviso no rodapé ficaria escondido atrás dela.
  String? _error;

  @override
  void dispose() {
    _clubCtrl.dispose();
    _weaponCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now(),
      helpText: 'Data da ida ao clube',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Hora',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minuto',
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final entry = HabitualityEntry(
      date: DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute),
      // Campo mantido no modelo por compatibilidade — não é mais escolhido
      // pelo usuário nesta tela (era o que vinculava o registro à ideia de
      // habitualidade oficial, causando confusão).
      activity: ActivityType.treino.code,
      club: _clubCtrl.text.trim(),
      caliber: _weaponCtrl.text.trim().isEmpty ? null : _weaponCtrl.text.trim(),
      // Campo mantido no modelo/banco por compatibilidade com registros
      // antigos — o app não pergunta mais quantos disparos foram dados.
      shots: 0,
      createdAt: DateTime.now(),
    );
    try {
      await widget.onSave(entry);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Não foi possível salvar o registro. Tente de novo.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final date = PickerField(
      icon: Icons.calendar_today_rounded,
      label: 'Data',
      value: DateFormat('dd/MM/yyyy').format(_date),
      onTap: _pickDate,
    );
    final time = PickerField(
      icon: Icons.access_time_rounded,
      label: 'Hora',
      value: _time.format(context),
      onTap: _pickTime,
    );
    // Lado a lado só quando cabe: com fonte grande, um embaixo do outro.
    final narrow = media.size.width < 340 || media.textScaler.scale(14) > 18;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, media.viewInsets.bottom + 20),
        child: Form(
          autovalidateMode: AutovalidateMode.onUserInteractionIfError,
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Registrar ida ao clube',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              if (narrow) ...[
                date,
                const SizedBox(height: 12),
                time,
              ] else
                Row(
                  children: [
                    Expanded(child: date),
                    const SizedBox(width: 12),
                    Expanded(child: time),
                  ],
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _clubCtrl,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Clube'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _weaponCtrl,
                style: const TextStyle(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Arma usada (opcional)', hintText: 'Ex: Pistola 380'),
              ),
              if (widget.weaponSuggestions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in widget.weaponSuggestions)
                      ChoicePill(
                        label: label,
                        selected: _weaponCtrl.text == label,
                        onTap: () => setState(() => _weaponCtrl.text = label),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: AppColors.statusUrgent, fontSize: 14)),
                const SizedBox(height: 8),
              ],
              ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
                      )
                    : const Text('Salvar registro'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
