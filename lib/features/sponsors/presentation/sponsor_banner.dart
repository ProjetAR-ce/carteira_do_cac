import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../data/ad_metrics_preference.dart';
import '../data/sponsor_service.dart';
import 'providers/sponsor_provider.dart';

/// Publicidade do dashboard: um quadrado para clubes e outro para
/// despachantes. Espaço sem anunciante não aparece; sem nenhum, o painel
/// inteiro some.
class SponsorBanner extends ConsumerStatefulWidget {
  /// Troca o registro de impressões nos testes.
  final ValueChanged<String>? onImpression;

  const SponsorBanner({super.key, this.onImpression});

  @override
  ConsumerState<SponsorBanner> createState() => _SponsorBannerState();
}

class _SponsorBannerState extends ConsumerState<SponsorBanner> with WidgetsBindingObserver {
  static const _rotationSeconds = 6;

  Timer? _timer;
  int _seconds = 0;
  int _rotation = 0;
  bool _resumed = true;

  /// Chave de cada quadrado, para medir se ele está mesmo na tela.
  final _slotKeys = {for (final c in SponsorCategory.values) c: GlobalKey()};

  /// Anúncio visto na última checagem de cada quadrado: só conta quem
  /// continuar visível na seguinte, um segundo depois.
  final Map<SponsorCategory, String> _seen = {};

  /// Já contados desde que o app foi aberto. Cada anúncio vale uma impressão
  /// por abertura; as voltas do rodízio não inflam o número do anunciante.
  final Set<String> _counted = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused) {
      _counted.clear();
      _seen.clear();
      unawaited(SponsorService.instance.enviarImpressoes());
    } else if (_resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    // Sem isso, quem saísse rápido do dashboard não contaria impressão.
    unawaited(SponsorService.instance.enviarImpressoes());
    super.dispose();
  }

  Map<SponsorCategory, List<Sponsor>> _bySlot(List<Sponsor> sponsors) => {
        for (final c in SponsorCategory.values)
          if (sponsors.any((s) => s.category == c))
            c: [for (final s in sponsors) if (s.category == c) s],
      };

  Sponsor _current(List<Sponsor> list) => list[_rotation % list.length];

  void _syncTimer(Map<SponsorCategory, List<Sponsor>> slots) {
    if (slots.isEmpty) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (!mounted) return;
    // Outra tela ou uma janela por cima, ou app em segundo plano: nem conta
    // nem troca o anúncio.
    if (!_resumed || !(ModalRoute.of(context)?.isCurrent ?? true)) {
      _seen.clear();
      return;
    }

    final slots = _bySlot(ref.read(sponsorsProvider));
    for (final MapEntry(key: category, value: list) in slots.entries) {
      final id = _current(list).id;
      if (!_isVisible(category)) {
        _seen.remove(category);
      } else if (_seen[category] != id) {
        _seen[category] = id;
      } else if (_counted.add(id)) {
        (widget.onImpression ?? SponsorService.instance.registrarImpressao)(id);
      }
    }

    final rotates = slots.values.any((list) => list.length > 1);
    if (rotates && _seen.isNotEmpty) {
      if (++_seconds % _rotationSeconds == 0) setState(() => _rotation++);
    } else if (!rotates && slots.values.every((list) => _counted.contains(list.first.id))) {
      // Nada a trocar e tudo contado: para até a próxima reconstrução.
      _timer?.cancel();
      _timer = null;
    }
  }

  /// Pelo menos metade do quadrado dentro da área visível da lista.
  bool _isVisible(SponsorCategory category) {
    final slotContext = _slotKeys[category]!.currentContext;
    final box = slotContext?.findRenderObject();
    if (slotContext == null || box is! RenderBox || !box.attached || !box.hasSize) return false;

    final rect = box.localToGlobal(Offset.zero) & box.size;
    var area = Offset.zero & MediaQuery.sizeOf(context);
    final viewport = Scrollable.maybeOf(slotContext)?.context.findRenderObject();
    if (viewport is RenderBox && viewport.hasSize) {
      area = area.intersect(viewport.localToGlobal(Offset.zero) & viewport.size);
    }
    final visible = rect.intersect(area);
    if (visible.width <= 0 || visible.height <= 0) return false;
    return visible.width * visible.height >= rect.width * rect.height / 2;
  }

  Future<void> _open(Sponsor sponsor) async {
    final link = sponsor.link;
    if (link == null || !link.isScheme('https')) return;
    final metrics = await AdMetricsPreference.instance.isEnabled();
    try {
      await launchUrl(SponsorService.clickUri(link, metricsEnabled: metrics), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _report(Sponsor sponsor) async {
    final messenger = ScaffoldMessenger.of(context);
    final subject = Uri.encodeComponent('Denúncia de anúncio no ${AppConstants.appName}');
    final body = Uri.encodeComponent(
      'Anunciante: ${sponsor.name}\nCódigo do anúncio: ${sponsor.id}\n\nConte o que há de errado:\n',
    );
    var ok = false;
    try {
      ok = await launchUrl(Uri(
        scheme: 'mailto',
        path: AppConstants.contactEmail,
        query: 'subject=$subject&body=$body',
      ));
    } catch (_) {}
    if (ok) return;
    // Aparelho sem app de e-mail: a denúncia precisa continuar possível.
    await Clipboard.setData(const ClipboardData(text: AppConstants.contactEmail));
    messenger.showSnackBar(const SnackBar(
      content: Text(
        'Escreva para ${AppConstants.contactEmail} (endereço copiado).',
        style: TextStyle(color: AppColors.textPrimary),
      ),
      backgroundColor: AppColors.surfaceCard,
    ));
  }

  void _showOptions(Sponsor sponsor) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  sponsor.name.isEmpty ? 'Publicidade' : sponsor.name,
                  style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
                ),
                subtitle: const Text(
                  'Publicidade paga pelo anunciante. Seus dados e seu acervo não são usados para '
                  'escolher este anúncio.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              if (sponsor.link != null)
                ListTile(
                  leading: const Icon(Icons.open_in_new_rounded, color: AppColors.accent),
                  title: const Text('Abrir anúncio', style: TextStyle(color: AppColors.textPrimary)),
                  onTap: () {
                    Navigator.pop(sheet);
                    _open(sponsor);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: AppColors.accent),
                title: const Text('Denunciar anúncio', style: TextStyle(color: AppColors.textPrimary)),
                onTap: () {
                  Navigator.pop(sheet);
                  _report(sponsor);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slots = _bySlot(ref.watch(sponsorsProvider));
    _syncTimer(slots);
    if (slots.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Publicidade',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              // Um anunciante sozinho não vira um quadrado do tamanho da tela.
              final side = math.min((constraints.maxWidth - 10) / 2, 200.0);
              return Row(
                spacing: 10,
                children: [
                  for (final MapEntry(key: category, value: list) in slots.entries)
                    SizedBox.square(
                      key: _slotKeys[category],
                      dimension: side,
                      child: _buildSponsor(_current(list)),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSponsor(Sponsor sponsor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 400),
        child: Stack(
          key: ValueKey(sponsor.id),
          fit: StackFit.expand,
          children: [
            Semantics(
              label: 'Publicidade: ${sponsor.name}',
              button: sponsor.link != null,
              child: GestureDetector(
                onTap: sponsor.link == null ? null : () => _open(sponsor),
                onLongPress: () => _showOptions(sponsor),
                child: Image.file(
                  File(sponsor.imagePath),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.surfaceCard,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(12),
                    child: ExcludeSemantics(
                      child: Text(
                        sponsor.name,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: 'Opções do anúncio',
                onPressed: () => _showOptions(sponsor),
                icon: const DecoratedBox(
                  decoration: BoxDecoration(color: Color(0xB3000000), shape: BoxShape.circle),
                  child: Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(Icons.more_vert_rounded, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
