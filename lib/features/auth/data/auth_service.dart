import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AuthService {
  static final AuthService instance = AuthService._();
  AuthService._();

  final _storage = const FlutterSecureStorage();
  final _localAuth = LocalAuthentication();

  static const _pinKey = 'cac_pin_hash';
  static const _biometricEnabledKey = 'cac_biometric_enabled';
  static const _authSetupKey = 'cac_auth_setup';
  static const _authPromptSeenKey = 'cac_auth_prompt_seen';
  static const _pinBackfillSeenKey = 'cac_pin_backfill_seen';

  Future<bool> isAuthSetup() async {
    final v = await _storage.read(key: _authSetupKey);
    return v == 'true';
  }

  Future<bool> hasPinConfigured() async {
    return (await _storage.read(key: _pinKey)) != null;
  }

  /// Se o usuário já viu a tela de "quer proteger o app?" na primeira
  /// abertura — evita perguntar de novo em toda inicialização.
  Future<bool> hasSeenAuthPrompt() async {
    final v = await _storage.read(key: _authPromptSeenKey);
    return v == 'true';
  }

  Future<void> markAuthPromptSeen() async {
    await _storage.write(key: _authPromptSeenKey, value: 'true');
  }

  /// Usuários que ativaram o bloqueio do celular antes desta versão nunca
  /// tiveram um PIN de backup cadastrado — se a digital/Face ID falhar (ou
  /// mudar no aparelho), ficam sem como entrar no app. Esse flag controla
  /// se já oferecemos, uma vez, a chance de cadastrar o PIN retroativamente.
  Future<bool> hasSeenPinBackfillPrompt() async {
    final v = await _storage.read(key: _pinBackfillSeenKey);
    return v == 'true';
  }

  Future<void> markPinBackfillPromptSeen() async {
    await _storage.write(key: _pinBackfillSeenKey, value: 'true');
  }

  /// Ativa a proteção do app usando diretamente a biometria/PIN/padrão já
  /// configurados no aparelho, sem exigir um PIN separado do app.
  Future<void> enableDeviceLock() async {
    await _storage.write(key: _biometricEnabledKey, value: 'true');
    await _storage.write(key: _authSetupKey, value: 'true');
  }

  Future<bool> isBiometricEnabled() async {
    final v = await _storage.read(key: _biometricEnabledKey);
    return v == 'true';
  }

  Future<bool> canUseBiometric() async {
    try {
      final available = await _localAuth.canCheckBiometrics;
      final supported = await _localAuth.isDeviceSupported();
      return available && supported;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Autentique-se para acessar sua Carteira CAC',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }

  String _hashPin(String pin) {
    final bytes = utf8.encode('${pin}carteiracac_salt_2024');
    return sha256.convert(bytes).toString();
  }

  Future<void> setupPin(String pin, {bool enableBiometric = false}) async {
    await _storage.write(key: _pinKey, value: _hashPin(pin));
    await _storage.write(key: _biometricEnabledKey, value: enableBiometric.toString());
    await _storage.write(key: _authSetupKey, value: 'true');
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: _pinKey);
    if (stored == null) return false;
    return stored == _hashPin(pin);
  }

  Future<void> clearAuth() async {
    await _storage.deleteAll();
  }
}
