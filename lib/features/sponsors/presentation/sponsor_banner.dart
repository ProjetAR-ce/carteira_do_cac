import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../data/sponsor_service.dart';
import 'providers/sponsor_provider.dart';

/// Painel de apoio do dashboard: três quadrados iguais, um para cada tipo
/// de anunciante — Clube, Loja e Despachante, nessa ordem da esquerda para
/// a direita. Cada quadrado só mostra quem pagou por aquele espaço; sem
/// patrocinador, ele explica ao usuário o que vai encontrar ali (e o toque
/// abre o contato de quem quer anunciar).
class SponsorBanner extends ConsumerStatefulWidget {
  const SponsorBanner({super.key});

  @override
  ConsumerState<SponsorBanner> createState() => _SponsorBannerState();
}

class _SponsorBannerState extends ConsumerState<SponsorBanner> {
  Timer? _timer;
  int _tick = 0;

  /// Quem já foi contabilizado em cada quadrado. Sem isso, cada rebuild da
  /// tela contaria uma impressão nova e inflaria o número entregue ao
  /// patrocinador.
  final Map<SponsorCategory, String> _jaContado = {};

  @override
  void dispose() {
    _timer?.cancel();
    // Sair do dashboard fecha o lote pendente: sem isso, quem abrisse e
    // fechasse o app rápido não contaria nenhuma impressão.
    SponsorService.instance.enviarImpressoes();
    super.dispose();
  }

  /// Conta uma impressão por banner efetivamente exibido — na primeira vez
  /// que ele aparece e a cada troca do rodízio, nunca a cada rebuild.
  void _contabilizar(Map<SponsorCategory, List<Sponsor>> slots) {
    for (final spec in _SlotSpec.all) {
      final lista = slots[spec.category]!;
      if (lista.isEmpty) continue;
      final visivel = lista[_tick % lista.length];
      if (_jaContado[spec.category] != visivel.id) {
        _jaContado[spec.category] = visivel.id;
        SponsorService.instance.registrarImpressao(visivel.id);
      }
    }
  }

  /// Só liga o rodízio quando algum quadrado tem mais de um anunciante —
  /// com um patrocinador por categoria a tela fica totalmente estática.
  void _syncTimer(bool needsRotation) {
    if (needsRotation && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 6), (_) {
        if (mounted) setState(() => _tick++);
      });
    } else if (!needsRotation) {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _open(Sponsor sponsor) async {
    final link = sponsor.link;
    if (link == null || link.isEmpty) return;
    try {
      await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _openAdvertiseContact(_SlotSpec slot) async {
    final uri = Uri(
      scheme: 'mailto',
      path: 'projetoarce@gmail.com',
      query: 'subject=${Uri.encodeComponent('Quero anunciar no Carteira do CAC (${slot.title})')}',
    );
    try {
      await launchUrl(uri);
    } catch (_) {}
  }

  /// Distribui os patrocinadores pelos três espaços. Quem veio sem
  /// categoria (ou com uma categoria desconhecida no JSON) preenche os
  /// espaços que sobraram, da esquerda para a direita, em vez de ficar
  /// invisível.
  Map<SponsorCategory, List<Sponsor>> _bySlot(List<Sponsor> sponsors) {
    final map = {for (final c in SponsorCategory.values) c: <Sponsor>[]};
    final unassigned = <Sponsor>[];
    for (final s in sponsors) {
      if (s.category != null) {
        map[s.category]!.add(s);
      } else {
        unassigned.add(s);
      }
    }
    for (final s in unassigned) {
      final empty = SponsorCategory.values.where((c) => map[c]!.isEmpty).toList();
      if (empty.isEmpty) break;
      map[empty.first]!.add(s);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final slots = _bySlot(ref.watch(sponsorsProvider));
    _syncTimer(slots.values.any((list) => list.length > 1));

    // Depois do frame: contar impressão é efeito colateral e não pode
    // acontecer no meio da construção da árvore.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _contabilizar(slots);
    });

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'APOIO',
            style: TextStyle(
              color: AppColors.textDisabled,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            spacing: 10,
            children: [
              for (final spec in _SlotSpec.all)
                Expanded(child: _buildSlot(spec, slots[spec.category]!)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSlot(_SlotSpec spec, List<Sponsor> sponsors) {
    final child = sponsors.isEmpty
        ? _buildPlaceholder(spec)
        : _buildSponsor(sponsors[_tick % sponsors.length]);

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AnimatedSwitcher(duration: const Duration(milliseconds: 400), child: child),
      ),
    );
  }

  Widget _buildSponsor(Sponsor sponsor) {
    return GestureDetector(
      key: ValueKey(sponsor.id),
      onTap: () => _open(sponsor),
      child: Image.file(
        File(sponsor.imagePath),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => Container(color: AppColors.surfaceCard),
      ),
    );
  }

  /// Espaço ainda sem anunciante: em vez de um buraco na tela, diz ao
  /// usuário o que ele vai encontrar ali quando houver patrocinador.
  ///
  /// O conteúdo é montado numa largura de referência fixa e o FittedBox
  /// encolhe tudo junto quando o quadrado é menor (celular pequeno ou fonte
  /// aumentada no sistema) — assim o texto nunca estoura o quadrado.
  Widget _buildPlaceholder(_SlotSpec spec) {
    return GestureDetector(
      key: ValueKey('empty-${spec.category.code}'),
      onTap: () => _openAdvertiseContact(spec),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(14),
        ),
        padding: const EdgeInsets.all(6),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 84,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(spec.icon, size: 20, color: AppColors.accent),
                const SizedBox(height: 5),
                const Text(
                  'Aqui você encontra informações sobre',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textDisabled, fontSize: 8, height: 1.2),
                ),
                const SizedBox(height: 3),
                Text(
                  spec.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ordem e identidade visual de cada quadrado do painel.
class _SlotSpec {
  final SponsorCategory category;
  final String title;
  final IconData icon;

  const _SlotSpec(this.category, this.title, this.icon);

  static const all = [
    _SlotSpec(SponsorCategory.clube, 'Clubes de Tiro', Icons.my_location_rounded),
    _SlotSpec(SponsorCategory.loja, 'Lojas', Icons.storefront_rounded),
    _SlotSpec(SponsorCategory.despachante, 'Despachantes', Icons.assignment_ind_rounded),
  ];
}
