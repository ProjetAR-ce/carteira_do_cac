import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/sponsor_service.dart';

final sponsorsProvider = StateNotifierProvider<SponsorsNotifier, List<Sponsor>>(
  (ref) => SponsorsNotifier()..init(),
);

/// Expõe primeiro o cache local (instantâneo, funciona offline) e depois,
/// se houver internet, o resultado atualizado do servidor.
class SponsorsNotifier extends StateNotifier<List<Sponsor>> {
  SponsorsNotifier() : super(const []);

  Future<void> init() async {
    final cached = await SponsorService.instance.loadCached();
    if (mounted && cached.isNotEmpty) state = cached;

    final fresh = await SponsorService.instance.refresh();
    if (mounted && fresh != null) state = fresh;
  }
}
