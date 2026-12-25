import 'package:carteira_cac/features/auth/data/auth_service.dart';
import 'package:carteira_cac/features/auth/data/pin_hasher.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final auth = AuthService.instance;
  const storage = FlutterSecureStorage();
  var now = DateTime(2026, 12, 25, 12);

  void start([Map<String, String> values = const {}]) {
    FlutterSecureStorage.setMockInitialValues({...values});
    now = DateTime(2026, 12, 25, 12);
    auth.clock = () => now;
  }

  group('PBKDF2', () {
    test('confere com vetores conhecidos (HMAC-SHA256)', () {
      expect(
        hex(PinHasher.pbkdf2('password'.codeUnits, 'salt'.codeUnits, 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        hex(PinHasher.pbkdf2('password'.codeUnits, 'salt'.codeUnits, 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
    });

    test('o mesmo PIN gera textos diferentes e os dois conferem', () async {
      final a = await PinHasher.hash('1234', iterations: 10);
      final b = await PinHasher.hash('1234', iterations: 10);
      expect(a, isNot(b));
      expect(await PinHasher.verify('1234', a), isTrue);
      expect(await PinHasher.verify('1234', b), isTrue);
      expect(await PinHasher.verify('1235', a), isFalse);
    });

    test('texto corrompido não confere nem estoura', () async {
      expect(await PinHasher.verify('1234', r'pbkdf2-sha256$x$y'), isFalse);
      expect(await PinHasher.verify('1234', r'pbkdf2-sha256$10$***$***'), isFalse);
      expect(await PinHasher.verify('1234', ''), isFalse);
    });
  });

  group('migração da 1.0.4', () {
    // SHA-256('1234' + sal fixo), calculado fora do app.
    const legado = '6613ef79b86295213ad3fdc6b0f6fc9e364a058f39cd4f01f47bf721c080b034';
    const antigos = {
      'cac_pin_hash': legado,
      'cac_auth_setup': 'true',
      'cac_biometric_enabled': 'true',
    };

    test('PIN antigo entra e é regravado no formato novo', () async {
      start(antigos);
      expect(await auth.verifyPin('1234'), isTrue);
      final novo = await storage.read(key: 'cac_pin_hash');
      expect(novo, startsWith(r'pbkdf2-sha256$'));
      expect(await auth.verifyPin('1234'), isTrue);
      expect(await auth.isBiometricEnabled(), isTrue);
    });

    test('PIN errado não altera o hash antigo', () async {
      start(antigos);
      expect(await auth.verifyPin('9999'), isFalse);
      expect(await storage.read(key: 'cac_pin_hash'), legado);
    });
  });

  group('limite de tentativas', () {
    Future<void> errar(int vezes) async {
      for (var i = 0; i < vezes; i++) {
        expect(await auth.verifyPin('0000'), isFalse);
      }
    }

    test('espera cresce e o PIN certo não passa durante a espera', () async {
      start();
      await auth.setupPin('1234');
      await errar(4);
      expect(await auth.pinLockRemaining(), Duration.zero);
      await errar(1);
      expect(await auth.pinLockRemaining(), const Duration(seconds: 30));
      expect(await auth.verifyPin('1234'), isFalse);

      now = now.add(const Duration(seconds: 31));
      await errar(1);
      expect(await auth.pinLockRemaining(), const Duration(minutes: 1));

      now = now.add(const Duration(seconds: 61));
      expect(await auth.verifyPin('1234'), isTrue);
      await errar(4);
      expect(await auth.pinLockRemaining(), Duration.zero);
    });

    test('contagem fica gravada (sobrevive a fechar o app)', () async {
      start();
      await auth.setupPin('1234');
      await errar(3);
      expect(await storage.read(key: 'cac_pin_failures'), '3');
    });

    test('relógio atrasado não estica a espera', () async {
      start();
      await auth.setupPin('1234');
      await errar(5);
      now = now.subtract(const Duration(days: 30));
      expect(await auth.pinLockRemaining(), const Duration(seconds: 30));
      now = now.add(const Duration(seconds: 31));
      expect(await auth.pinLockRemaining(), Duration.zero);
    });

    test('teto de 1 hora', () {
      expect(AuthService.waitAfter(50), const Duration(hours: 1));
    });
  });

  test('trocar o PIN mantém a biometria', () async {
    start();
    await auth.setupPin('1234', enableBiometric: true);
    await auth.setupPin('5678');
    expect(await auth.isBiometricEnabled(), isTrue);
    expect(await auth.verifyPin('5678'), isTrue);
    expect(await auth.verifyPin('1234'), isFalse);
  });

  test('clearAuth apaga só as chaves próprias', () async {
    start({'outra_coisa': 'fica'});
    await auth.setupPin('1234');
    await auth.clearAuth();
    expect(await auth.isAuthSetup(), isFalse);
    expect(await auth.hasPinConfigured(), isFalse);
    expect(await storage.read(key: 'outra_coisa'), 'fica');
  });
}
