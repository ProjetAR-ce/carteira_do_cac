import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/habituality_entry.dart';
import '../../weapons/presentation/providers/weapon_provider.dart';
import '../data/habituality_pdf.dart';
import 'providers/habituality_provider.dart';
import '../../../shared/widgets/responsive_body.dart';

/// Lembrete de frequências: registro pessoal e simples de idas ao clube
/// (data, hora, clube, arma usada), com exportação em PDF.
///
/// De propósito NÃO tenta ser o comprovante oficial de habitualidade — esse
/// é sempre o livro/ata do próprio clube. Isso evita confundir o atirador
/// sobre o que vale legalmente (feedback direto de atiradores testando o
/// app).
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Nenhum registro neste ano para gerar o relatório.'),
        backgroundColor: AppColors.surfaceCard,
      ));
      return;
    }
    setState(() => _exporting = true);
    try {
      final file = await HabitualityPdf.generate(year: _year, entries: entries);
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Lembrete de frequências $_year — Carteira do CAC',
      );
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
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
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
            _buildStats(entries),
            Expanded(
              child: entriesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                error: (e, _) => Center(child: Text('Erro: $e', style: const TextStyle(color: AppColors.statusUrgent))),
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
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        children: years.map((y) {
          final selected = y == _year;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('$y'),
              selected: selected,
              onSelected: (_) => setState(() => _year = y),
              selectedColor: AppColors.accent,
              backgroundColor: AppColors.surfaceCard,
              labelStyle: TextStyle(
                color: selected ? AppColors.textOnAccent : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// Só o total de idas ao clube. O somatório de disparos saiu de
  /// propósito: somar tiros de calibres diferentes num número só não
  /// significa nada e ainda dava a entender que o app controla a munição
  /// gasta (feedback de atiradores testando o app).
  Widget _buildStats(List<HabitualityEntry> entries) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          _statCard('${entries.length}', entries.length == 1 ? 'Registro' : 'Registros'),
        ],
      ),
    );
  }

  Widget _statCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.accent)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.event_note_rounded, size: 52, color: AppColors.textDisabled),
            SizedBox(height: 12),
            Text('Nenhum registro neste ano',
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 15)),
            SizedBox(height: 4),
            Text(
              'Anote cada ida ao clube: data, hora, clube e arma usada.\nO comprovante oficial de habitualidade continua sendo o do seu clube — isso aqui é só o seu controle pessoal.',
              style: TextStyle(color: AppColors.textDisabled, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<HabitualityEntry> entries) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    final timeFmt = DateFormat('HH:mm');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      itemCount: entries.length,
      itemBuilder: (_, i) {
        final e = entries[i];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: InkWell(
            onLongPress: () => _confirmDelete(e),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.event_note_rounded, color: AppColors.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.club,
                            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                        const SizedBox(height: 2),
                        Text(
                          '${dateFmt.format(e.date)} · ${timeFmt.format(e.date)}'
                          '${e.caliber != null && e.caliber!.isNotEmpty ? ' · ${e.caliber}' : ''}',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.textDisabled),
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.all(6),
                    onPressed: () => _confirmDelete(e),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _confirmDelete(HabitualityEntry e) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Excluir registro?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Este registro será removido.',
            style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusUrgent),
            onPressed: () {
              ref.read(habitualityProvider(_year).notifier).remove(e.id!);
              Navigator.pop(ctx);
            },
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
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
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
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
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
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
    await widget.onSave(entry);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yyyy');
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Registrar frequência',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text(
              'Ex: 07/08/2026 - 17:30 - Clube XYZ - Pistola 380',
              style: TextStyle(color: AppColors.textDisabled, fontSize: 12),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Text(dateFmt.format(_date), style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _pickTime,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded, size: 16, color: AppColors.textSecondary),
                          const SizedBox(width: 8),
                          Text(_time.format(context), style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clubCtrl,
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
                children: widget.weaponSuggestions.map((label) {
                  return GestureDetector(
                    onTap: () => setState(() => _weaponCtrl.text = label),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnAccent))
                    : const Text('Salvar registro'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
