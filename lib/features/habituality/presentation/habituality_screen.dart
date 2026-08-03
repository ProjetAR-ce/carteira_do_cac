import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/ammo_entry.dart';
import '../../../shared/models/habituality_entry.dart';
import '../../ammo/presentation/providers/ammo_provider.dart';
import '../data/habituality_pdf.dart';
import 'providers/habituality_provider.dart';

/// Registro de habitualidade: treinos e competições por ano, com relatório
/// em PDF para a renovação do CR.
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
        text: 'Relatório de habitualidade $_year — Carteira do CAC',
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
        title: const Text('Habitualidade'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Relatório PDF',
            icon: _exporting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent))
                : const Icon(Icons.picture_as_pdf_outlined),
            onPressed: _exporting ? null : () => _exportPdf(entries),
          ),
        ],
      ),
      body: Column(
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

  Widget _buildStats(List<HabitualityEntry> entries) {
    final shots = entries.fold<int>(0, (sum, e) => sum + e.shots);
    final competitions = entries.where((e) => e.activityType == ActivityType.competicao).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          _statCard('${entries.length}', 'Registros'),
          const SizedBox(width: 10),
          _statCard('$competitions', 'Competições'),
          const SizedBox(width: 10),
          _statCard('$shots', 'Disparos'),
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
            Icon(Icons.gps_fixed_rounded, size: 52, color: AppColors.textDisabled),
            SizedBox(height: 12),
            Text('Nenhum registro neste ano',
                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600, fontSize: 15)),
            SizedBox(height: 4),
            Text(
              'Registre cada treino ou competição.\nNa renovação, gere o relatório em PDF pelo botão acima.',
              style: TextStyle(color: AppColors.textDisabled, fontSize: 13),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<HabitualityEntry> entries) {
    final fmt = DateFormat('dd/MM/yyyy');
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
                    child: Icon(e.activityType.icon, color: AppColors.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${e.activityType.label} — ${e.club}',
                            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                        const SizedBox(height: 2),
                        Text(
                          '${fmt.format(e.date)}${e.caliber != null ? ' · ${e.caliber}' : ''}${e.shots > 0 ? ' · ${e.shots} disparos' : ''}',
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
        content: const Text('Este registro de habitualidade será removido.',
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddHabitualitySheet(
        lastClub: entries.isNotEmpty ? entries.first.club : '',
        lastCaliber: entries.isNotEmpty ? (entries.first.caliber ?? '') : '',
        onSave: (entry, discountAmmo) async {
          await ref.read(habitualityProvider(entry.date.year).notifier).add(entry);
          if (discountAmmo && entry.caliber != null && entry.shots > 0) {
            await ref.read(ammoEntriesProvider.notifier).add(AmmoEntry(
                  date: entry.date,
                  caliber: entry.caliber!,
                  quantity: entry.shots,
                  entryType: AmmoEntryType.consumo.code,
                  notes: '${entry.activityType.label} — ${entry.club}',
                  createdAt: DateTime.now(),
                ));
          }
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
  final String lastCaliber;
  final Future<void> Function(HabitualityEntry entry, bool discountAmmo) onSave;

  const _AddHabitualitySheet({required this.lastClub, required this.lastCaliber, required this.onSave});

  @override
  State<_AddHabitualitySheet> createState() => _AddHabitualitySheetState();
}

class _AddHabitualitySheetState extends State<_AddHabitualitySheet> {
  final _formKey = GlobalKey<FormState>();
  late final _clubCtrl = TextEditingController(text: widget.lastClub);
  late final _caliberCtrl = TextEditingController(text: widget.lastCaliber);
  final _shotsCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  ActivityType _activity = ActivityType.treino;
  bool _discountAmmo = true;
  bool _saving = false;

  @override
  void dispose() {
    _clubCtrl.dispose();
    _caliberCtrl.dispose();
    _shotsCtrl.dispose();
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final entry = HabitualityEntry(
      date: _date,
      activity: _activity.code,
      club: _clubCtrl.text.trim(),
      caliber: _caliberCtrl.text.trim().isEmpty ? null : _caliberCtrl.text.trim(),
      shots: int.tryParse(_shotsCtrl.text.trim()) ?? 0,
      createdAt: DateTime.now(),
    );
    await widget.onSave(entry, _discountAmmo);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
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
            const Text('Registrar habitualidade',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(
              children: ActivityType.values.map((t) {
                final selected = _activity == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(t.icon, size: 16, color: selected ? AppColors.textOnAccent : AppColors.textSecondary),
                    label: Text(t.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _activity = t),
                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.surfaceVariant,
                    labelStyle: TextStyle(
                      color: selected ? AppColors.textOnAccent : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            GestureDetector(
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
                    Text(fmt.format(_date), style: const TextStyle(color: AppColors.textPrimary, fontSize: 14)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clubCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Clube / local'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _caliberCtrl,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(labelText: 'Calibre (opcional)'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _shotsCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(labelText: 'Disparos'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _discountAmmo,
              onChanged: (v) => setState(() => _discountAmmo = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.accent,
              title: const Text('Descontar do estoque de munição',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ),
            const SizedBox(height: 8),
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
