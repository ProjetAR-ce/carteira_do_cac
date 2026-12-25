import 'package:carteira_cac/features/auth/data/auth_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Cofre copiado de outro celular sem a chave do Keystore: toda leitura de
/// valor existente falha.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const localAuth = MethodChannel('plugins.flutter.io/local_auth');
  final auth = AuthService.instance;
  var stored = <String>{};

  setUp(() {
    stored = {'cac_auth_setup', 'cac_pin_hash'};
    messenger.setMockMethodCallHandler(storage, (call) async {
      final key = (call.arguments as Map)['key'] as String?;
      if (call.method == 'read' && stored.contains(key)) {
        throw PlatformException(code: 'Exception encountered', message: 'read');
      }
      if (call.method == 'delete') stored.remove(key);
      return null;
    });
  });

  void device({required bool supported, required bool authenticates}) {
    messenger.setMockMethodCallHandler(localAuth, (call) async {
      return call.method == 'authenticate' ? authenticates : supported;
    });
  }

  test('não estoura e continua trancado', () async {
    expect(await auth.isStorageUnreadable(), isTrue);
    expect(await auth.isAuthSetup(), isTrue);
    expect(await auth.hasPinConfigured(), isFalse);
    expect(await auth.verifyPin('1234'), isFalse);
  });

  test('sem confirmar o bloqueio do celular, não libera', () async {
    device(supported: true, authenticates: false);
    expect(await auth.recoverUnreadableStorage(), isFalse);
    expect(stored, isNotEmpty);
  });

  test('confirmando, limpa só a proteção e libera', () async {
    device(supported: true, authenticates: true);
    expect(await auth.recoverUnreadableStorage(), isTrue);
    expect(await auth.isStorageUnreadable(), isFalse);
    expect(await auth.isAuthSetup(), isFalse);
  });

  test('celular sem bloqueio nenhum não prende a pessoa para fora', () async {
    device(supported: false, authenticates: false);
    expect(await auth.recoverUnreadableStorage(), isTrue);
  });
}
