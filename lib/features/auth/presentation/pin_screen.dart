import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_colors.dart';
import '../data/auth_service.dart';

enum PinMode { verify, setup, confirm }

class PinScreen extends StatefulWidget {
  final PinMode mode;
  final String? pinToConfirm;
  const PinScreen({super.key, required this.mode, this.pinToConfirm});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  String _error = '';
  bool _loading = false;
  late AnimationController _shakeCtrl;

  static const _pinLength = 4;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _addDigit(String digit) {
    if (_pin.length >= _pinLength || _loading) return;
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
      }
    } else if (widget.mode == PinMode.setup) {
      if (!mounted) return;
      final confirmed = await Navigator.of(context).push<bool>(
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
        await AuthService.instance.setupPin(_pin);
        if (mounted) Navigator.of(context).pop(true);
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
    final title = widget.mode == PinMode.verify
        ? 'Digite seu PIN'
        : widget.mode == PinMode.confirm
            ? 'Confirme o PIN'
            : 'Crie um PIN de 4 dígitos';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.mode == PinMode.setup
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
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.mode == PinMode.verify) ...[
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: AppColors.accentGradient,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(Icons.lock_rounded, size: 36, color: AppColors.textOnAccent),
                ),
                const SizedBox(height: 24),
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
              if (_error.isNotEmpty)
                Text(
                  _error,
                  style: const TextStyle(color: AppColors.statusUrgent, fontSize: 13),
                ).animate().shakeX(hz: 4, amount: 4),
              const SizedBox(height: 32),
              _buildDots(),
              const SizedBox(height: 48),
              _buildKeypad(),
              const SizedBox(height: 24),
            ],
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
          child: const Icon(Icons.backspace_outlined, color: AppColors.textSecondary, size: 24),
        ),
      ),
    );
  }
}
