import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../data/sponsor_service.dart';
import 'providers/sponsor_provider.dart';

/// Carrossel discreto de banners de apoiadores no dashboard. Se não houver
/// nenhum banner (primeira execução offline, ou lista vazia), não ocupa
/// espaço algum na tela.
class SponsorBanner extends ConsumerStatefulWidget {
  const SponsorBanner({super.key});

  @override
  ConsumerState<SponsorBanner> createState() => _SponsorBannerState();
}

class _SponsorBannerState extends ConsumerState<SponsorBanner> {
  final _controller = PageController();
  Timer? _timer;
  int _page = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _syncTimer(int count) {
    if (count > 1 && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 6), (_) {
        if (!mounted || !_controller.hasClients) return;
        final next = (_page + 1) % count;
        _controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      });
    } else if (count <= 1) {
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

  @override
  Widget build(BuildContext context) {
    final sponsors = ref.watch(sponsorsProvider);
    if (sponsors.isEmpty) return const SizedBox.shrink();
    _syncTimer(sponsors.length);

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
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 3,
              child: PageView.builder(
                controller: _controller,
                itemCount: sponsors.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => _open(sponsors[i]),
                  child: Image.file(
                    File(sponsors[i].imagePath),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(color: AppColors.surfaceCard),
                  ),
                ),
              ),
            ),
          ),
          if (sponsors.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(sponsors.length, (i) {
                final active = i == _page;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 14 : 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: active ? AppColors.accent : AppColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
