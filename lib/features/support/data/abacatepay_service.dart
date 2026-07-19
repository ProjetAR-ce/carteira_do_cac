import 'dart:convert';
import 'dart:io';
import '../../../core/constants/secrets.dart';

/// Cobrança PIX criada no checkout transparente da AbacatePay.
class PixCharge {
  final String id;
  final String brCode; // copia-e-cola
  final String brCodeBase64; // imagem PNG (data URI)
  final String status;

  const PixCharge({
    required this.id,
    required this.brCode,
    required this.brCodeBase64,
    required this.status,
  });

  /// Bytes da imagem do QR code (remove o prefixo `data:image/png;base64,`).
  List<int> get qrPngBytes {
    final b64 = brCodeBase64.contains(',') ? brCodeBase64.split(',').last : brCodeBase64;
    return base64Decode(b64);
  }
}

/// Integração mínima com a AbacatePay (docs.abacatepay.com) para a doação
/// "Apoie o app": cria um QR Code PIX e consulta o status até o pagamento.
class AbacatePayService {
  static final AbacatePayService instance = AbacatePayService._();
  AbacatePayService._();

  static const _base = 'https://api.abacatepay.com/v2';

  bool get isConfigured => Secrets.abacatePayApiKey.isNotEmpty;

  /// Cria a cobrança PIX. [amountCents] em centavos (mínimo R$ 1,00).
  /// Lança [AbacatePayException] com mensagem amigável em caso de erro.
  Future<PixCharge> createPix(int amountCents) async {
    final body = jsonEncode({
      'method': 'PIX',
      'data': {
        'amount': amountCents,
        'description': 'Apoio ao app Carteira do CAC',
        'expiresIn': 900,
      },
    });

    final json = await _request('POST', '$_base/transparents/create', body: body);
    final data = json['data'] as Map<String, dynamic>;
    return PixCharge(
      id: data['id'] as String,
      brCode: data['brCode'] as String,
      brCodeBase64: data['brCodeBase64'] as String,
      status: data['status'] as String? ?? 'PENDING',
    );
  }

  /// Consulta o status atual: PENDING, PAID, EXPIRED...
  Future<String> checkStatus(String id) async {
    final json = await _request('GET', '$_base/transparents/check?id=$id');
    final data = json['data'] as Map<String, dynamic>;
    return data['status'] as String? ?? 'PENDING';
  }

  Future<Map<String, dynamic>> _request(String method, String url, {String? body}) async {
    if (!isConfigured) {
      throw AbacatePayException('Doações indisponíveis nesta versão do app.');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.openUrl(method, Uri.parse(url));
      req.headers.set('Authorization', 'Bearer ${Secrets.abacatePayApiKey}');
      req.headers.contentType = ContentType.json;
      if (body != null) req.write(body);

      final res = await req.close().timeout(const Duration(seconds: 20));
      final text = await res.transform(utf8.decoder).join();
      final json = jsonDecode(text) as Map<String, dynamic>;

      if (res.statusCode < 200 || res.statusCode >= 300 || json['success'] == false) {
        throw AbacatePayException(
          (json['error'] as String?) ?? 'Não foi possível gerar o PIX agora. Tente novamente.',
        );
      }
      return json;
    } on AbacatePayException {
      rethrow;
    } on SocketException {
      throw AbacatePayException('Sem conexão com a internet. A doação precisa de internet.');
    } catch (_) {
      throw AbacatePayException('Não foi possível gerar o PIX agora. Tente novamente.');
    } finally {
      client.close();
    }
  }
}

class AbacatePayException implements Exception {
  final String message;
  AbacatePayException(this.message);
  @override
  String toString() => message;
}
