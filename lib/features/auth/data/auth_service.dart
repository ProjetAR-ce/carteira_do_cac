import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'pin_hasher.dart';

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
  static const _pinFailuresKey = 'cac_pin_failures';
  static const _pinLockedUntilKey = 'cac_pin_locked_until';

  static const _ownKeys = [
    _pinKey,
    _biometricEnabledKey,
    _authSetupKey,
    _authPromptSeenKey,
    _pinBackfillSeenKey,
    _pinFailuresKey,
    _pinLockedUntilKey,
  ];

  /// Erros de PIN permitidos antes da primeira espera.
  static const freeAttempts = 5;

  /// Relógio trocável nos testes.
  DateTime Function() clock = DateTime.now;

  /// Muda a cada autenticação bem-sucedida (PIN ou bloqueio do celular).
  /// A cobertura de bloqueio usa isso para se fechar.
  final ValueNotifier<int> authSuccesses = ValueNotifier(0);
  DateTime? _lastSuccess;
  DateTime? get lastSuccess => _lastSuccess;

  /// `true` depois que a pessoa passou da tela de bloqueio nesta execução.
  bool sessionUnlocked = false;

  bool _authInProgress = false;
  bool get authInProgress => _authInProgress;

  /// Última resposta de [isAuthSetup], para decidir na hora (sem esperar o
  /// cofre) se o app precisa trancar ao voltar do segundo plano.
  bool _protectedCache = false;
  bool get isProtectedCached => _protectedCache;

  void _markSuccess() {
    _lastSuccess = clock();
    authSuccesses.value++;
  }

  @visibleForTesting
  void debugMarkSuccess() => _markSuccess();

  // ---------- Leitura tolerante do cofre ----------

  /// Valor ilegível (ex.: o arquivo do cofre veio de outro aparelho, mas a
  /// chave do Keystore não) vira `null` aqui e é tratado por
  /// [isStorageUnreadable], em vez de travar a abertura do app.
  Future<String?> _read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (e) {
      debugPrint('Cofre: falha ao ler $key (${e.runtimeType})');
      return null;
    }
  }

  /// `true` se há dados de proteção gravados que não podem ser lidos.
  Future<bool> isStorageUnreadable() async {
    for (final key in const [_authSetupKey, _pinKey, _biometricEnabledKey]) {
      try {
        await _storage.read(key: key);
      } catch (_) {
        return true;
      }
    }
    return false;
  }

  /// Saída para quando [isStorageUnreadable]: confirma a pessoa pelo bloqueio
  /// do celular e apaga só a proteção ilegível; o acervo não é tocado. Se o
  /// celular não tem bloqueio nenhum, não existe o que conferir, então libera
  /// (a alternativa seria perder o acesso aos dados para sempre).
  Future<bool> recoverUnreadableStorage() async {
    bool supported;
    try {
      supported = await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
    if (supported && !await authenticateBiometric()) return false;
    await clearAuth();
    return true;
  }

  /// O Keychain do iPhone sobrevive à desinstalação. Numa instalação nova,
  /// sem banco no aparelho, um PIN antigo só trancaria um app vazio.
  Future<void> discardLeftoversOnFreshInstall({required bool hasDatabase}) async {
    if (!Platform.isIOS || hasDatabase) return;
    try {
      await clearAuth();
    } catch (e) {
      debugPrint('Cofre: falha na limpeza inicial (${e.runtimeType})');
    }
  }

  // ---------- Estado ----------

  /// Com o cofre ilegível responde `true`: na dúvida, o app fica trancado.
  Future<bool> isAuthSetup() async {
    try {
      _protectedCache = await _storage.read(key: _authSetupKey) == 'true';
    } catch (_) {
      _protectedCache = true;
    }
    return _protectedCache;
  }

  Future<bool> hasPinConfigured() async => (await _read(_pinKey)) != null;

  /// Se o usuário já viu a tela de "quer proteger o app?" na primeira
  /// abertura — evita perguntar de novo em toda inicialização.
  Future<bool> hasSeenAuthPrompt() async => await _read(_authPromptSeenKey) == 'true';

  Future<void> markAuthPromptSeen() => _writeFlag(_authPromptSeenKey);

  /// Usuários que ativaram o bloqueio do celular antes desta versão nunca
  /// tiveram um PIN de backup cadastrado — se a digital/Face ID falhar (ou
  /// mudar no aparelho), ficam sem como entrar no app. Esse flag controla
  /// se já oferecemos, uma vez, a chance de cadastrar o PIN retroativamente.
  Future<bool> hasSeenPinBackfillPrompt() async => await _read(_pinBackfillSeenKey) == 'true';

  Future<void> markPinBackfillPromptSeen() => _writeFlag(_pinBackfillSeenKey);

  /// Lembrete de "já perguntei": se não gravar, no máximo pergunta de novo.
  Future<void> _writeFlag(String key) async {
    try {
      await _storage.write(key: key, value: 'true');
    } catch (e) {
      debugPrint('Cofre: falha ao gravar $key (${e.runtimeType})');
    }
  }

  // ---------- Bloqueio do celular ----------

  /// Ativa a proteção do app usando diretamente a biometria/PIN/padrão já
  /// configurados no aparelho.
  Future<void> enableDeviceLock() async {
    await _storage.write(key: _biometricEnabledKey, value: 'true');
    await _storage.write(key: _authSetupKey, value: 'true');
    _protectedCache = true;
  }

  Future<bool> isBiometricEnabled() async => await _read(_biometricEnabledKey) == 'true';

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
    if (_authInProgress) return false;
    _authInProgress = true;
    try {
      final ok = await _localAuth.authenticate(
        localizedReason: 'Confirme que é você para acessar a Carteira do CAC',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      if (ok) _markSuccess();
      return ok;
    } catch (_) {
      return false;
    } finally {
      _authInProgress = false;
    }
  }

  // ---------- PIN ----------

  /// Grava o PIN. [enableBiometric] nulo mantém a escolha atual: trocar o PIN
  /// não desliga a entrada por biometria.
  Future<void> setupPin(String pin, {bool? enableBiometric}) async {
    await _storage.write(key: _pinKey, value: await PinHasher.hash(pin));
    if (enableBiometric != null) {
      await _storage.write(key: _biometricEnabledKey, value: enableBiometric.toString());
    }
    await _storage.write(key: _authSetupKey, value: 'true');
    await _resetFailures();
    _protectedCache = true;
  }

  /// Confere o PIN. Durante a espera por excesso de erros responde sempre
  /// `false`, mesmo com o PIN certo — veja [pinLockRemaining].
  Future<bool> verifyPin(String pin) async {
    final stored = await _read(_pinKey);
    if (stored == null) return false;
    if (await pinLockRemaining() > Duration.zero) return false;

    // O erro é contado antes da conferência: fechar o app no meio não
    // devolve a tentativa.
    final failures = await _failures() + 1;
    await _storage.write(key: _pinFailuresKey, value: '$failures');
    final wait = waitAfter(failures);
    if (wait > Duration.zero) {
      await _storage.write(
        key: _pinLockedUntilKey,
        value: '${clock().add(wait).millisecondsSinceEpoch}',
      );
    }

    if (!await PinHasher.verify(pin, stored)) return false;

    await _resetFailures();
    if (PinHasher.isLegacy(stored)) {
      try {
        await _storage.write(key: _pinKey, value: await PinHasher.hash(pin));
      } catch (e) {
        // O hash antigo continua valendo; tenta de novo no próximo acerto.
        debugPrint('Cofre: falha ao atualizar o PIN (${e.runtimeType})');
      }
    }
    _markSuccess();
    return true;
  }

  /// Espera imposta depois de [failures] erros seguidos.
  static Duration waitAfter(int failures) {
    if (failures < freeAttempts) return Duration.zero;
    return switch (failures - freeAttempts) {
      0 => const Duration(seconds: 30),
      1 => const Duration(minutes: 1),
      2 => const Duration(minutes: 5),
      3 => const Duration(minutes: 15),
      _ => const Duration(hours: 1),
    };
  }

  /// Quanto falta para poder tentar o PIN de novo.
  Future<Duration> pinLockRemaining() async {
    final until = int.tryParse(await _read(_pinLockedUntilKey) ?? '');
    if (until == null) return Duration.zero;
    final remaining = DateTime.fromMillisecondsSinceEpoch(until).difference(clock());
    if (remaining <= Duration.zero) return Duration.zero;
    // Relógio do celular atrasado: a espera nunca passa do previsto.
    final max = waitAfter(await _failures());
    if (remaining <= max) return remaining;
    await _storage.write(
      key: _pinLockedUntilKey,
      value: '${clock().add(max).millisecondsSinceEpoch}',
    );
    return max;
  }

  Future<int> _failures() async => int.tryParse(await _read(_pinFailuresKey) ?? '') ?? 0;

  Future<void> _resetFailures() async {
    await _storage.delete(key: _pinFailuresKey);
    await _storage.delete(key: _pinLockedUntilKey);
  }

  /// Remove PIN e bloqueio. Apaga só as chaves deste serviço. A tela que
  /// chama deve usar `removeProtection` (pin_setup_helper.dart), que exige a
  /// autenticação atual antes.
  Future<void> clearAuth() async {
    for (final key in _ownKeys) {
      await _storage.delete(key: key);
    }
    _protectedCache = false;
  }
}
