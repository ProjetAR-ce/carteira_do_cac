import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_constants.dart';
import 'ad_metrics_preference.dart';

/// Espaços de publicidade do dashboard, na ordem em que aparecem na tela.
enum SponsorCategory {
  clube('clube'),
  despachante('despachante');

  final String code;
  const SponsorCategory(this.code);

  /// Aceita variações comuns do JSON ('Clubes', 'despachantes'). Qualquer
  /// outra coisa devolve null e o anúncio é ignorado. Loja fica de fora de
  /// propósito: as lojas de apps proíbem facilitar a venda de armas e munição.
  static SponsorCategory? fromCode(String? code) {
    if (code == null) return null;
    final normalized = code.trim().toLowerCase();
    for (final c in SponsorCategory.values) {
      if (normalized == c.code || normalized == '${c.code}s') return c;
    }
    return null;
  }
}

/// Anunciante exibido no dashboard. [imagePath] aponta para a cópia local da
/// imagem: a tela nunca depende da rede para desenhar.
class Sponsor {
  final String id;
  final String name;

  /// Destino do toque, sempre https; null quando o anúncio não abre nada.
  final Uri? link;
  final String imagePath;
  final SponsorCategory category;

  const Sponsor({
    required this.id,
    required this.name,
    this.link,
    required this.imagePath,
    required this.category,
  });
}

/// Mantém os anúncios funcionando sem internet: o app mostra o que está em
/// cache e, quando há conexão, atualiza em segundo plano. Sem internet e sem
/// cache nada aparece, e nenhum erro é mostrado ao usuário.
class SponsorService {
  static final SponsorService instance = SponsorService._();
  SponsorService._();

  static const _cacheFileName = 'sponsors.json';

  // Limites do que é baixado. O painel do site aceita imagem de até 2 MB.
  static const _maxListBytes = 256 * 1024;
  static const _maxImageBytes = 2 * 1024 * 1024;
  static const _maxSponsors = 30;

  /// Impressões ainda não enviadas. Vão num lote só, para não gastar a
  /// internet do usuário com um envio por anúncio.
  final List<String> _impressoesPendentes = [];
  Timer? _timerEnvio;

  /// O servidor recusa lotes maiores que 60; enviamos antes de chegar lá.
  static const _maxLote = 50;

  /// Registra que um anúncio apareceu na tela, se a pessoa permitiu a
  /// contagem. Não faz rede: só agenda.
  Future<void> registrarImpressao(String sponsorId) async {
    if (!await AdMetricsPreference.instance.isEnabled()) return;
    _impressoesPendentes.add(sponsorId);
    if (_impressoesPendentes.length >= _maxLote) {
      unawaited(enviarImpressoes());
      return;
    }
    _timerEnvio ??= Timer(const Duration(seconds: 12), enviarImpressoes);
  }

  /// Envia o lote acumulado. Se falhar, as impressões são descartadas:
  /// repetir poderia contar duas vezes o que o servidor já recebeu.
  Future<void> enviarImpressoes() async {
    _timerEnvio?.cancel();
    _timerEnvio = null;
    if (_impressoesPendentes.isEmpty) return;

    final lote = List<String>.from(_impressoesPendentes);
    _impressoesPendentes.clear();
    // A permissão pode ter sido retirada depois que o lote começou.
    if (!await AdMetricsPreference.instance.isEnabled()) return;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.postUrl(Uri.parse(AppConstants.sponsorEventsUrl));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'impressoes': lote}));
      final res = await req.close().timeout(const Duration(seconds: 10));
      await res.drain<void>();
    } catch (_) {
      // Sem internet: o usuário não precisa saber.
    } finally {
      client.close(force: true);
    }
  }

  /// Endereço a abrir no toque. Sem permissão de contagem leva `m=0`, que
  /// pede ao nosso redirecionador (`/r/<id>`) para não registrar o clique.
  static Uri clickUri(Uri link, {required bool metricsEnabled}) =>
      metricsEnabled || link.pathSegments.firstOrNull != 'r'
          ? link
          : link.replace(queryParameters: {...link.queryParameters, 'm': '0'});

  Future<Directory> _cacheDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'sponsors'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Anúncios em cache. Passa pelo mesmo filtro da rede, porque o cache pode
  /// ter sido gravado por uma versão antiga do app, que aceitava loja.
  Future<List<Sponsor>> loadCached() async {
    try {
      final dir = await _cacheDir();
      final file = File(p.join(dir.path, _cacheFileName));
      if (!await file.exists()) return const [];
      final entries = jsonDecode(await file.readAsString()) as List;
      final sponsors = <Sponsor>[];
      for (final e in entries.whereType<Map<String, dynamic>>()) {
        final category = SponsorCategory.fromCode(e['category']?.toString());
        final fileName = e['file']?.toString();
        if (category == null || fileName == null) continue;
        final imagePath = p.join(dir.path, p.basename(fileName));
        if (!await File(imagePath).exists()) continue;
        sponsors.add(Sponsor(
          id: '${e['id']}',
          name: '${e['name'] ?? ''}',
          link: safeLink(e['link']),
          imagePath: imagePath,
          category: category,
        ));
      }
      return sponsors;
    } catch (_) {
      return const [];
    }
  }

  /// Busca a lista no servidor e baixa as imagens que ainda não estão em
  /// cache. Devolve null se estiver offline ou se qualquer coisa falhar; aí
  /// quem chamou mantém o que já estava na tela.
  Future<List<Sponsor>?> refresh() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final body = await _get(client, AppConstants.sponsorsUrl, _maxListBytes);
      if (body == null) return null;

      final entries = parseList(utf8.decode(body));
      final dir = await _cacheDir();

      final cacheEntries = <Map<String, dynamic>>[];
      final keepFiles = <String>{_cacheFileName};
      for (final e in entries) {
        // O nome leva um resumo da URL: imagem nova invalida o cache.
        final digest = sha256.convert(utf8.encode(e.imageUrl)).toString().substring(0, 16);
        final fileName = '${e.id}_$digest';
        final imageFile = File(p.join(dir.path, fileName));
        if (!await imageFile.exists() && !await _downloadImage(client, e.imageUrl, imageFile)) {
          continue;
        }
        keepFiles.add(fileName);
        cacheEntries.add({
          'id': e.id,
          'name': e.name,
          'link': e.link?.toString(),
          'category': e.category.code,
          'file': fileName,
        });
      }

      await File(p.join(dir.path, _cacheFileName)).writeAsString(jsonEncode(cacheEntries));

      // Remove imagens de quem saiu da lista.
      await for (final f in dir.list()) {
        if (f is File && !keepFiles.contains(p.basename(f.path))) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }

      return await loadCached();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static final _validId = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  /// Lê a resposta do servidor e descarta o que não serve: anúncio pausado,
  /// categoria fora de clube/despachante, id estranho (ele vira nome de
  /// arquivo), imagem fora de https e repetidos.
  @visibleForTesting
  static List<SponsorEntry> parseList(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final result = <String, SponsorEntry>{};
    for (final e in (data['sponsors'] as List).whereType<Map<String, dynamic>>()) {
      if (result.length >= _maxSponsors) break;
      final id = e['id'];
      final category = SponsorCategory.fromCode(e['category']?.toString());
      final image = safeLink(e['image']);
      if (e['active'] == false || category == null || image == null) continue;
      if (id is! String || !_validId.hasMatch(id)) continue;
      result.putIfAbsent(
        id,
        () => SponsorEntry(
          id: id,
          name: '${e['name'] ?? ''}',
          category: category,
          imageUrl: image.toString(),
          link: safeLink(e['link']),
        ),
      );
    }
    return result.values.toList();
  }

  /// Só endereço https completo; qualquer outra coisa vira null.
  static Uri? safeLink(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value.trim());
    return uri != null && uri.isScheme('https') && uri.host.isNotEmpty ? uri : null;
  }

  /// PNG, JPEG ou WebP, reconhecidos pelo começo do arquivo: o tipo que o
  /// servidor declara não garante o conteúdo.
  @visibleForTesting
  static bool isImage(List<int> b) {
    bool at(int start, List<int> magic) =>
        b.length >= start + magic.length &&
        [for (var i = 0; i < magic.length; i++) b[start + i] == magic[i]].every((ok) => ok);
    return at(0, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) ||
        at(0, const [0xFF, 0xD8, 0xFF]) ||
        (at(0, ascii.encode('RIFF')) && at(8, ascii.encode('WEBP')));
  }

  /// Baixa até [maxBytes]; passou disso, desiste. Só https, inclusive nos
  /// redirecionamentos.
  Future<Uint8List?> _get(HttpClient client, String url, int maxBytes) async {
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(seconds: 10));
      final insecure = res.redirects.any((r) => r.location.hasScheme && !r.location.isScheme('https'));
      if (res.statusCode != 200 || insecure || res.contentLength > maxBytes) return null;

      final bytes = BytesBuilder(copy: false);
      await for (final chunk in res.timeout(const Duration(seconds: 20))) {
        bytes.add(chunk);
        if (bytes.length > maxBytes) return null;
      }
      return bytes.takeBytes();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _downloadImage(HttpClient client, String url, File dest) async {
    final bytes = await _get(client, url, _maxImageBytes);
    if (bytes == null || !isImage(bytes)) return false;
    try {
      final tmp = File('${dest.path}.part');
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(dest.path);
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// Anúncio como veio do servidor, já conferido.
class SponsorEntry {
  final String id;
  final String name;
  final SponsorCategory category;
  final String imageUrl;
  final Uri? link;

  const SponsorEntry({
    required this.id,
    required this.name,
    required this.category,
    required this.imageUrl,
    this.link,
  });
}
