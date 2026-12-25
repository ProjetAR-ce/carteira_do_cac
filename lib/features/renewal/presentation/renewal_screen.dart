import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/models/renewal_models.dart';
import 'providers/renewal_provider.dart';

/// Renovação do CR: checklist persistente do que juntar e contatos de
/// apoio (despachante, advogado, clube) com atalho de WhatsApp e ligação.
class RenewalScreen extends ConsumerWidget {
  const RenewalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksAsync = ref.watch(renewalTasksProvider);
    final contactsAsync = ref.watch(renewalContactsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Renovação do CR'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Restaurar lista padrão',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () => _confirmReset(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          const Text(
            'A renovação é pedida no portal oficial (gov.br/pf). Confira nele o prazo e os documentos: '
            'esta lista é só para a sua organização, e as regras podem mudar.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14, height: 1.45),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                try {
                  await launchUrl(
                    Uri.parse('https://www.gov.br/pf/pt-br/assuntos/armas'),
                    mode: LaunchMode.externalApplication,
                  );
                } catch (_) {}
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Abrir o site oficial'),
            ),
          ),
          const SizedBox(height: 12),
          tasksAsync.when(
            loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
            error: (e, _) => const SizedBox(),
            data: (tasks) => _buildChecklist(context, ref, tasks),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Contatos de apoio',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
              TextButton.icon(
                onPressed: () => _showAddContactSheet(context, ref),
                icon: const Icon(Icons.add_rounded, size: 18, color: AppColors.accent),
                label: const Text('Adicionar', style: TextStyle(color: AppColors.accent, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          contactsAsync.when(
            loading: () => const SizedBox(),
            error: (e, _) => const SizedBox(),
            data: (contacts) => contacts.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.contact_phone_outlined, color: AppColors.textDisabled, size: 22),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Salve o contato do seu despachante, advogado ou clube para acionar rápido na renovação',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(children: contacts.map((c) => _ContactCard(contact: c)).toList()),
          ),
        ],
      ),
    );
  }

  Widget _buildChecklist(BuildContext context, WidgetRef ref, List<RenewalTask> tasks) {
    final done = tasks.where((t) => t.done).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Checklist de documentos',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            Text('$done/${tasks.length}',
                style: const TextStyle(color: AppColors.accent, fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 8),
        if (tasks.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: tasks.isEmpty ? 0 : done / tasks.length,
              minHeight: 6,
              backgroundColor: AppColors.surfaceCard,
              color: AppColors.accent,
            ),
          ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              for (final task in tasks)
                CheckboxListTile(
                  value: task.done,
                  onChanged: (_) => ref.read(renewalTasksProvider.notifier).toggle(task),
                  activeColor: AppColors.accent,
                  controlAffinity: ListTileControlAffinity.leading,
                  dense: true,
                  title: GestureDetector(
                    onLongPress: () => _confirmDeleteTask(context, ref, task),
                    child: Text(
                      task.title,
                      style: TextStyle(
                        color: task.done ? AppColors.textDisabled : AppColors.textPrimary,
                        fontSize: 13.5,
                        decoration: task.done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  secondary: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.textDisabled),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                    onPressed: () => _confirmDeleteTask(context, ref, task),
                  ),
                ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.add_rounded, color: AppColors.accent, size: 20),
                title: const Text('Adicionar item',
                    style: TextStyle(color: AppColors.accent, fontSize: 13.5, fontWeight: FontWeight.w600)),
                onTap: () => _showAddTaskDialog(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddTaskDialog(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Novo item', style: TextStyle(color: AppColors.textPrimary, fontSize: 17)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(labelText: 'Descrição'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              final title = ctrl.text.trim();
              if (title.isNotEmpty) ref.read(renewalTasksProvider.notifier).add(title);
              Navigator.pop(ctx);
            },
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteTask(BuildContext context, WidgetRef ref, RenewalTask task) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Remover item?', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(task.title, style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusUrgent),
            onPressed: () {
              ref.read(renewalTasksProvider.notifier).remove(task.id!);
              Navigator.pop(ctx);
            },
            child: const Text('Remover'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Restaurar lista padrão?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'O checklist volta ao padrão, desmarcado. Itens personalizados serão removidos.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              ref.read(renewalTasksProvider.notifier).reset();
              Navigator.pop(ctx);
            },
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }

  void _showAddContactSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _AddContactSheet(
        onSave: (contact) => ref.read(renewalContactsProvider.notifier).add(contact),
      ),
    );
  }
}

class _ContactCard extends ConsumerWidget {
  final RenewalContact contact;
  const _ContactCard({required this.contact});

  /// Só dígitos; se não vier com DDI, assume Brasil (55) para o wa.me.
  String get _whatsappNumber {
    final digits = (contact.phone ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';
    return digits.length <= 11 ? '55$digits' : digits;
  }

  Future<void> _openWhatsApp() async {
    if (_whatsappNumber.isEmpty) return;
    try {
      await launchUrl(Uri.parse('https://wa.me/$_whatsappNumber'), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _call() async {
    final phone = contact.phone;
    if (phone == null || phone.isEmpty) return;
    try {
      await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = contact.contactRole;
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(role.icon, color: AppColors.accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(contact.name,
                        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13.5)),
                    Text(
                      '${role.label}${contact.phone != null ? ' · ${contact.phone}' : ''}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (contact.phone != null && contact.phone!.isNotEmpty) ...[
                IconButton(
                  tooltip: 'WhatsApp',
                  icon: const Icon(Icons.chat_rounded, color: AppColors.statusOk, size: 20),
                  onPressed: _openWhatsApp,
                ),
                IconButton(
                  tooltip: 'Ligar',
                  icon: const Icon(Icons.call_rounded, color: AppColors.accent, size: 20),
                  onPressed: _call,
                ),
              ],
              IconButton(
                tooltip: 'Excluir',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textDisabled, size: 20),
                onPressed: () => _confirmDelete(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Remover contato?', style: TextStyle(color: AppColors.textPrimary)),
        content: Text(contact.name, style: const TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusUrgent),
            onPressed: () {
              ref.read(renewalContactsProvider.notifier).remove(contact.id!);
              Navigator.pop(ctx);
            },
            child: const Text('Remover'),
          ),
        ],
      ),
    );
  }
}

class _AddContactSheet extends StatefulWidget {
  final Future<void> Function(RenewalContact contact) onSave;
  const _AddContactSheet({required this.onSave});

  @override
  State<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<_AddContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  ContactRole _role = ContactRole.despachante;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await widget.onSave(RenewalContact(
      name: _nameCtrl.text.trim(),
      role: _role.code,
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      createdAt: DateTime.now(),
    ));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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
            const Text('Novo contato',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ContactRole.values.map((r) {
                final selected = _role == r;
                return ChoiceChip(
                  label: Text(r.label),
                  selected: selected,
                  onSelected: (_) => setState(() => _role = r),
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.surfaceVariant,
                  labelStyle: TextStyle(
                    color: selected ? AppColors.textOnAccent : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  side: BorderSide(color: selected ? AppColors.accent : AppColors.border),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameCtrl,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Nome'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Campo obrigatório' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: const InputDecoration(labelText: 'Telefone / WhatsApp (com DDD)'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnAccent))
                    : const Text('Salvar contato'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
