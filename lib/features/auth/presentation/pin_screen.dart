import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';
import 'pin_setup_helper.dart';

enum PinMode { verify, setup, confirm }

class PinScreen extends StatefulWidget {
  final PinMode mode;
  final String? pinToConfirm;

  /// Quem abre em [PinMode.setup] logo depois de autenticar a pessoa passa
  /// `true`; caso contrário a própria tela pede a autenticação atual antes de
  /// deixar trocar um PIN existente.
  final bool alreadyAuthenticated;

  const PinScreen({
    super.key,
    required this.mode,
    this.pinToConfirm,
    this.alreadyAuthenticated = false,
  });

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  String _error = '';
  bool _loading = false;
  bool _authorized = true;
  Duration _wait = Duration.zero;
  Timer? _waitTimer;
  late AnimationController _shakeCtrl;

  static const _pinLength = 4;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    if (widget.mode == PinMode.verify) _refreshWait();
    if (widget.mode == PinMode.setup && !widget.alreadyAuthenticated) {
      _authorized = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _requireCurrentAuth());
    }
  }

  Future<void> _requireCurrentAuth() async {
    final ok = await confirmCurrentAuth(context);
    if (!mounted) return;
    if (ok) {
      setState(() => _authorized = true);
    } else {
      Navigator.of(context).pop(false);
    }
  }

  /// Mostra a contagem regressiva enquanto o PIN está em espera por erros.
  Future<void> _refreshWait() async {
    final wait = await AuthService.instance.pinLockRemaining();
    if (!mounted) return;
    setState(() => _wait = wait);
    if (wait > Duration.zero) {
      _waitTimer ??= Timer.periodic(const Duration(seconds: 1), (_) => _refreshWait());
    } else {
      _waitTimer?.cancel();
      _waitTimer = null;
    }
  }

  String get _waitText {
    final s = _wait.inSeconds + 1;
    final time = s >= 60 ? '${s ~/ 60} min ${(s % 60).toString().padLeft(2, '0')} s' : '$s s';
    return 'Muitas tentativas erradas. Tente de novo em $time.';
  }

  void _showForgotPin() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('Esqueci o PIN', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'O PIN fica só neste celular e ninguém consegue recuperá-lo por você.\n\n'
          'Se você ativou o bloqueio do celular, volte e entre com ele. Depois é só criar outro PIN nas Configurações.\n\n'
          'Sem isso, a saída é reinstalar o app e restaurar o seu backup. Atenção: desinstalar apaga tudo o que está guardado aqui. Só faça isso se tiver o arquivo de backup e a senha dele.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendi')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _waitTimer?.cancel();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _addDigit(String digit) {
    if (_pin.length >= _pinLength || _loading || _wait > Duration.zero) return;
    setState(() {
      _pin += digit;
      _error = '';
    });
    if (_pin.length == _pinLength) _onPinComplete();
  }

  void _deleteDigit() {
    if (_pin.isEmpty || _loading) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _onPinComplete() async {
    setState(() => _loading = true);

    if (widget.mode == PinMode.verify) {
      final ok = await AuthService.instance.verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop(true);
      } else {
        _shake('PIN incorreto. Tente novamente.');
        await _refreshWait();
      }
    } else if (widget.mode == PinMode.setup) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      final confirmed = await navigator.push<bool>(
        MaterialPageRoute(
          builder: (_) => PinScreen(mode: PinMode.confirm, pinToConfirm: _pin),
        ),
      );
      if (!mounted) return;
      if (confirmed == true) {
        Navigator.of(context).pop(true);
      } else {
        _shake('Configuração cancelada. Tente novamente.');
      }
    } else if (widget.mode == PinMode.confirm) {
      if (_pin == widget.pinToConfirm) {
        try {
          await AuthService.instance.setupPin(_pin);
          if (mounted) Navigator.of(context).pop(true);
        } catch (_) {
          if (mounted) _shake('Não foi possível salvar o PIN. Tente novamente.');
        }
      } else {
        _shake('PINs não coincidem. Tente novamente.');
      }
    }

    if (mounted) setState(() => _loading = false);
  }

  void _shake(String error) {
    setState(() {
      _pin = '';
      _error = error;
    });
    _shakeCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!_authorized) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final title = widget.mode == PinMode.verify
        ? 'Digite seu PIN'
        : widget.mode == PinMode.confirm
            ? 'Confirme o PIN'
            : 'Crie um PIN de 4 dígitos';

    // Em tela baixa, tudo mais junto: "Esqueci o PIN" precisa aparecer sem rolar.
    final compact = MediaQuery.sizeOf(context).height < 720;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.mode != PinMode.verify
          ? AppBar(
              title: const Text('Configurar PIN'),
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.textPrimary,
            )
          : null,
      body: Container(
        decoration: widget.mode == PinMode.verify
            ? const BoxDecoration(gradient: AppColors.backgroundGradient)
            : null,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.mode == PinMode.verify) ...[
                Container(
                  width: compact ? 48 : 72,
                  height: compact ? 48 : 72,
                  decoration: BoxDecoration(
                    gradient: AppColors.accentGradient,
                    borderRadius: BorderRadius.circular(compact ? 12 : 18),
                  ),
                  child: Icon(Icons.lock_rounded, size: compact ? 24 : 36, color: AppColors.textOnAccent),
                ),
                SizedBox(height: compact ? 12 : 24),
              ],
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              // Espaço sempre reservado: o teclado não pode mudar de lugar
              // quando o aviso aparece.
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: _wait > Duration.zero
                      ? Text(
                          _waitText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.statusUrgent, fontSize: 14),
                        )
                      : _error.isNotEmpty
                          ? Text(
                              _error,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.statusUrgent, fontSize: 14),
                            ).animate().shakeX(hz: 4, amount: 4)
                          : null,
                ),
              ),
              SizedBox(height: compact ? 4 : 16),
              _buildDots(),
              SizedBox(height: compact ? 20 : 48),
              _buildKeypad(),
              SizedBox(height: compact ? 4 : 16),
              if (widget.mode == PinMode.verify)
                TextButton(
                  onPressed: _showForgotPin,
                  child: const Text('Esqueci o PIN', style: TextStyle(color: AppColors.textSecondary)),
                ),
              const SizedBox(height: 8),
            ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDots() {
    return AnimatedBuilder(
      animation: _shakeCtrl,
      builder: (context, child) {
        final shake = math.sin(_shakeCtrl.value * 12 * math.pi) * 8;
        return Transform.translate(
          offset: Offset(shake, 0),
          child: child,
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_pinLength, (i) {
          final filled = i < _pin.length;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? AppColors.accent : Colors.transparent,
              border: Border.all(
                color: filled ? AppColors.accent : AppColors.border,
                width: 2,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildKeypad() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 48),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: ['1', '2', '3'].map(_buildKey).toList()),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: ['4', '5', '6'].map(_buildKey).toList()),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: ['7', '8', '9'].map(_buildKey).toList()),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              const SizedBox(width: 72),
              _buildKey('0'),
              _buildDeleteKey(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKey(String digit) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _addDigit(digit),
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceCard,
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Text(
            digit,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteKey() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _deleteDigit,
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 72,
          height: 72,
          alignment: Alignment.center,
          child: const Icon(
            Icons.backspace_outlined,
            color: AppColors.textSecondary,
            size: 24,
            semanticLabel: 'Apagar',
          ),
        ),
      ),
    );
  }
}
