import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/ammo_entry.dart';
import '../../../shared/widgets/feedback.dart';
import 'providers/ammo_provider.dart';

/// Controle de munição: saldo por calibre e histórico de compras/consumo.
class AmmoScreen extends ConsumerWidget {
  const AmmoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balancesAsync = ref.watch(ammoBalancesProvider);
    final entriesAsync = ref.watch(ammoEntriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Munição'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          const Text('Saldo por calibre',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          balancesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
            error: (_, _) => ErrorNotice(
              message: 'Não foi possível calcular o saldo.',
              onRetry: () => ref.invalidate(ammoBalancesProvider),
            ),
            data: (balances) => balances.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.inventory_2_outlined, color: AppColors.textDisabled, size: 22),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Lance suas compras de munição para acompanhar o estoque por calibre',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )
                : Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: balances.entries.map((b) {
                      final negative = b.value < 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: negative
                                ? AppColors.statusUrgent.withValues(alpha: 0.5)
                                : AppColors.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(b.key,
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                            Text(
                              '${b.value}',
                              style: TextStyle(
                                color: negative ? AppColors.statusUrgent : AppColors.accent,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 24),
          const Text('Lançamentos',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          entriesAsync.when(
            loading: () => const SizedBox(),
            error: (_, _) => ErrorNotice(
              message: 'Não foi possível carregar os lançamentos.',
              onRetry: () => ref.invalidate(ammoEntriesProvider),
            ),
            data: (entries) => entries.isEmpty
                ? const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text('Nenhum lançamento ainda.',
                        style: TextStyle(color: AppColors.textDisabled, fontSize: 13)),
                  )
                : Column(children: entries.map((e) => _EntryCard(entry: e)).toList()),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(context, ref),
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.textOnAccent,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Lançar', style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    final entries = ref.read(ammoEntriesProvider).valueOrNull ?? [];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddAmmoSheet(
        lastCaliber: entries.isNotEmpty ? entries.first.caliber : '',
        onSave: (entry) => ref.read(ammoEntriesProvider.notifier).add(entry),
      ),
    );
  }
}

class _EntryCard extends ConsumerWidget {
  final AmmoEntry entry;
  const _EntryCard({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fmt = DateFormat('dd/MM/yyyy');
    final purchase = entry.isPurchase;
    final color = purchase ? AppColors.statusOk : AppColors.statusWarning;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: InkWell(
        onLongPress: () => _confirmDelete(context, ref),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  purchase ? Icons.add_circle_outline_rounded : Icons.remove_circle_outline_rounded,
                  color: color,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${purchase ? 'Compra' : 'Consumo'} - ${entry.caliber}',
                      style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${fmt.format(entry.date)}${entry.notes != null ? ' · ${entry.notes}' : ''}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${purchase ? '+' : '-'}${entry.quantity}',
                    style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    tooltip: 'Excluir lançamento',
                    icon: const Icon(Icons.delete_outline_rounded, size: 20, color: AppColors.statusUrgent),
                    onPressed: () => _confirmDelete(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Excluir lançamento?',
      message: 'O saldo do calibre será recalculado.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(ammoEntriesProvider.notifier).remove(entry.id!);
    } catch (_) {
      if (context.mounted) showMessage(context, 'Não foi possível excluir o lançamento. Tente de novo.');
    }
  }
}

class _AddAmmoSheet extends StatefulWidget {
  final String lastCaliber;
  final Future<void> Function(AmmoEntry entry) onSave;

  const _AddAmmoSheet({required this.lastCaliber, required this.onSave});

  @override
  State<_AddAmmoSheet> createState() => _AddAmmoSheetState();
}

class _AddAmmoSheetState extends State<_AddAmmoSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _caliberCtrl = TextEditingController(text: widget.lastCaliber);
  final _quantityCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  AmmoEntryType _type = AmmoEntryType.compra;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _caliberCtrl.dispose();
    _quantityCtrl.dispose();
    _notesCtrl.dispose();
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
    if (picked != null && mounted) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave(AmmoEntry(
        date: _date,
        caliber: _caliberCtrl.text.trim(),
        quantity: int.parse(_quantityCtrl.text.trim()),
        entryType: _type.code,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
        createdAt: DateTime.now(),
      ));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Não foi possível salvar o lançamento. Tente de novo.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return SingleChildScrollView(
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
            const Text('Lançar munição',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(
              children: AmmoEntryType.values.map((t) {
                final selected = _type == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(t.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _type = t),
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
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _caliberCtrl,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(labelText: 'Calibre'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Obrigatório' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _quantityCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(labelText: 'Quantidade'),
                    validator: (v) =>
                        (int.tryParse(v?.trim() ?? '') ?? 0) <= 0 ? 'Inválida' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Observações (opcional)'),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: AppColors.statusUrgent, fontSize: 14)),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnAccent))
                    : const Text('Salvar lançamento'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
