import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../core/constants/app_constants.dart';

/// Espaços de patrocínio do painel do dashboard, na ordem em que aparecem
/// na tela (esquerda para a direita). Cada anunciante ocupa o quadrado da
/// sua categoria — assim um clube nunca disputa espaço com uma loja.
enum SponsorCategory {
  clube('clube'),
  loja('loja'),
  despachante('despachante');

  final String code;
  const SponsorCategory(this.code);

  /// Aceita variações comuns do JSON ('Clubes', 'LOJA', 'despachantes').
  /// Retorna null quando a categoria não foi informada ou não é conhecida —
  /// nesse caso o banner encaixa o patrocinador em algum quadrado vago, em
  /// vez de simplesmente não mostrar ninguém.
  static SponsorCategory? fromCode(String? code) {
    if (code == null) return null;
    final normalized = code.trim().toLowerCase();
    for (final c in SponsorCategory.values) {
      if (normalized == c.code || normalized == '${c.code}s') return c;
    }
    return null;
  }
}

/// Patrocinador exibido no painel do dashboard. [imagePath] aponta para a
/// cópia local da imagem — o painel nunca depende da rede para renderizar.
class Sponsor {
  final String id;
  final String name;
  final String? link;
  final String imagePath;
  final SponsorCategory? category;

  const Sponsor({
    required this.id,
    required this.name,
    this.link,
    required this.imagePath,
    this.category,
  });
}

/// Mantém os banners funcionando offline: o app mostra imediatamente o que
/// está em cache e, quando há internet, atualiza o cache em segundo plano
/// a partir do sponsors.json remoto. Sem internet e sem cache, o banner
/// simplesmente não aparece — nenhum erro é mostrado ao usuário.
class SponsorService {
  static final SponsorService instance = SponsorService._();
  SponsorService._();

  static const _cacheFileName = 'sponsors.json';

  /// Impressões ainda não enviadas. Elas são acumuladas e vão num lote só —
  /// um POST por banner exibido gastaria a internet do usuário à toa.
  final List<String> _impressoesPendentes = [];
  Timer? _timerEnvio;

  /// O servidor recusa lotes maiores que isso; enviamos antes de chegar lá.
  static const _maxLote = 50;

  /// Registra que um banner apareceu na tela. Não faz rede: só agenda.
  void registrarImpressao(String sponsorId) {
    if (_impressoesPendentes.length >= _maxLote) return;
    _impressoesPendentes.add(sponsorId);

    if (_impressoesPendentes.length >= _maxLote) {
      enviarImpressoes();
      return;
    }
    _timerEnvio ??= Timer(const Duration(seconds: 12), enviarImpressoes);
  }

  /// Envia o lote acumulado. Falhou? As impressões são descartadas em vez de
  /// acumular para sempre — estatística de banner não vale segurar memória
  /// nem repetir requisição no 4G do usuário.
  Future<void> enviarImpressoes() async {
    _timerEnvio?.cancel();
    _timerEnvio = null;
    if (_impressoesPendentes.isEmpty) return;

    final lote = List<String>.from(_impressoesPendentes);
    _impressoesPendentes.clear();

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.postUrl(Uri.parse(AppConstants.sponsorEventsUrl));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'impressoes': lote}));
      final res = await req.close().timeout(const Duration(seconds: 10));
      await res.drain<void>();
    } catch (_) {
      // Sem internet: segue a vida, o usuário não precisa saber.
    } finally {
      client.close();
    }
  }

  Future<Directory> _cacheDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'sponsors'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<List<Sponsor>> loadCached() async {
    try {
      final dir = await _cacheDir();
      final file = File(p.join(dir.path, _cacheFileName));
      if (!await file.exists()) return const [];
      final entries = jsonDecode(await file.readAsString()) as List;
      final sponsors = <Sponsor>[];
      for (final e in entries.cast<Map<String, dynamic>>()) {
        final imagePath = p.join(dir.path, e['file'] as String);
        if (await File(imagePath).exists()) {
          sponsors.add(Sponsor(
            id: e['id'] as String,
            name: e['name'] as String,
            link: e['link'] as String?,
            imagePath: imagePath,
            category: SponsorCategory.fromCode(e['category'] as String?),
          ));
        }
      }
      return sponsors;
    } catch (_) {
      return const [];
    }
  }

  /// Busca o sponsors.json remoto e baixa as imagens que ainda não estão
  /// em cache. Retorna a lista atualizada, ou null se estiver offline ou
  /// qualquer coisa falhar (o chamador mantém o cache atual).
  Future<List<Sponsor>?> refresh() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final body = await _get(client, AppConstants.sponsorsUrl);
      if (body == null) return null;

      final data = jsonDecode(body) as Map<String, dynamic>;
      final entries = (data['sponsors'] as List? ?? const []).cast<Map<String, dynamic>>();
      final dir = await _cacheDir();

      final cacheEntries = <Map<String, dynamic>>[];
      final keepFiles = <String>{_cacheFileName};
      for (final e in entries) {
        if (e['active'] == false) continue;
        final id = e['id'] as String?;
        final imageUrl = e['image'] as String?;
        if (id == null || imageUrl == null) continue;

        // O nome do arquivo carrega um hash da URL: trocar a imagem de um
        // patrocinador (nova URL) invalida o cache automaticamente.
        final ext = p.extension(Uri.parse(imageUrl).path);
        final fileName = '${id}_${imageUrl.hashCode.toRadixString(16)}$ext';
        final imageFile = File(p.join(dir.path, fileName));
        if (!await imageFile.exists()) {
          final ok = await _download(client, imageUrl, imageFile);
          if (!ok) continue;
        }

        keepFiles.add(fileName);
        cacheEntries.add({
          'id': id,
          'name': e['name'] ?? '',
          'link': e['link'],
          'category': e['category'],
          'file': fileName,
        });
      }

      await File(p.join(dir.path, _cacheFileName)).writeAsString(jsonEncode(cacheEntries));

      // Remove imagens de patrocinadores que saíram da lista.
      await for (final f in dir.list()) {
        if (f is File && !keepFiles.contains(p.basename(f.path))) {
          try {
            await f.delete();
          } catch (_) {}
        }
      }

      return loadCached();
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  Future<String?> _get(HttpClient client, String url) async {
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _download(HttpClient client, String url, File dest) async {
    try {
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return false;
      final tmp = File('${dest.path}.part');
      await res.pipe(tmp.openWrite());
      await tmp.rename(dest.path);
      return true;
    } catch (_) {
      return false;
    }
  }
}
