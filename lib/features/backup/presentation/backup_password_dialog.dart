import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../data/backup_service.dart';

/// Pede a senha do backup. Ao criar ([isNew]) exige tamanho mínimo e repetição;
/// ao abrir um arquivo aceita qualquer senha, porque versões antigas do app
/// permitiam senhas mais curtas.
Future<String?> askBackupPassword(BuildContext context, {required bool isNew}) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BackupPasswordDialog(isNew: isNew),
    );

class _BackupPasswordDialog extends StatefulWidget {
  final bool isNew;
  const _BackupPasswordDialog({required this.isNew});

  @override
  State<_BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<_BackupPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _password.text);
  }

  Widget _field(
    TextEditingController controller,
    String label,
    FormFieldValidator<String> validator, {
    bool first = false,
    bool last = false,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: !_visible,
      autocorrect: false,
      enableSuggestions: false,
      autofocus: first,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      onFieldSubmitted: last ? (_) => _submit() : null,
      style: const TextStyle(color: AppColors.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        errorMaxLines: 2,
        suffixIcon: first
            ? IconButton(
                tooltip: _visible ? 'Esconder senha' : 'Mostrar senha',
                icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                onPressed: () => setState(() => _visible = !_visible),
              )
            : null,
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.surfaceCard,
      title: Text(
        widget.isNew ? 'Crie a senha do backup' : 'Senha do backup',
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 18),
      ),
      content: Form(
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.isNew
                  ? 'Anote esta senha e guarde separada do arquivo. Sem ela ninguém abre o backup, '
                      'nem nós: não há como recuperar.'
                  : 'É a senha escolhida quando este backup foi criado. Não é o PIN do app.',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            const SizedBox(height: 16),
            _field(
              _password,
              'Senha',
              (v) {
                final length = (v ?? '').length;
                if (length == 0) return 'Digite a senha';
                if (widget.isNew && length < BackupService.minPasswordLength) {
                  return 'Use pelo menos ${BackupService.minPasswordLength} caracteres';
                }
                return null;
              },
              first: true,
              last: !widget.isNew,
            ),
            if (widget.isNew) ...[
              const SizedBox(height: 12),
              _field(
                _repeat,
                'Repita a senha',
                (v) => v == _password.text ? null : 'As senhas não são iguais',
                last: true,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: _submit, child: const Text('Continuar')),
      ],
    );
  }
}
