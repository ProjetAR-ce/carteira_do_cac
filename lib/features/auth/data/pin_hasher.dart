import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Derivação e conferência do PIN.
///
/// Formato guardado: `pbkdf2-sha256$iterações$sal(base64)$hash(base64)`.
/// As iterações ficam no próprio texto para poderem subir no futuro sem
/// invalidar PINs já cadastrados. Quem protege de verdade um PIN de 4 dígitos
/// é o limite de tentativas e o cofre do sistema (Keystore/Keychain); a
/// derivação lenta com sal por aparelho é a segunda camada.
class PinHasher {
  PinHasher._();

  static const _prefix = 'pbkdf2-sha256';
  static const defaultIterations = 60000;

  static Future<String> hash(String pin, {int iterations = defaultIterations}) async {
    final random = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => random.nextInt(256)));
    final key = await _derive(pin, salt, iterations);
    return '$_prefix\$$iterations\$${base64Encode(salt)}\$${base64Encode(key)}';
  }

  static Future<bool> verify(String pin, String stored) async {
    if (isLegacy(stored)) {
      return constantTimeEquals(utf8.encode(legacyHash(pin)), utf8.encode(stored));
    }
    final parts = stored.split(r'$');
    if (parts.length != 4) return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 1) return false;
    try {
      final key = await _derive(pin, base64Decode(parts[2]), iterations);
      return constantTimeEquals(key, base64Decode(parts[3]));
    } on FormatException {
      return false;
    }
  }

  /// Hash das versões até a 1.0.4: SHA-256 com sal fixo.
  static bool isLegacy(String stored) => !stored.startsWith('$_prefix\$');

  static String legacyHash(String pin) =>
      sha256.convert(utf8.encode('${pin}carteiracac_salt_2024')).toString();

  static bool constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  // Fora da thread da interface: leva algumas centenas de ms no celular.
  static Future<Uint8List> _derive(String pin, Uint8List salt, int iterations) =>
      Isolate.run(() => pbkdf2(utf8.encode(pin), salt, iterations));

  /// PBKDF2-HMAC-SHA256 com saída de 32 bytes (um único bloco).
  static Uint8List pbkdf2(List<int> password, List<int> salt, int iterations) {
    final hmac = Hmac(sha256, password);
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final out = Uint8List.fromList(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    return out;
  }
}
