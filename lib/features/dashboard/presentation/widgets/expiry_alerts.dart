import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/document_model.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/document_card.dart';
import '../../../../shared/widgets/document_labels.dart';
import '../../../documents/presentation/providers/document_provider.dart';
import '../../../weapons/presentation/providers/weapon_provider.dart';

/// A partir de quantos dias antes o documento aparece no topo da tela.
const upcomingDays = 30;

/// Dentro deste prazo (ou já vencido) o aviso é destacado em vermelho.
const urgentDays = 7;

/// Documentos vencidos ou que vencem em até [upcomingDays] dias, do mais
/// atrasado para o mais distante.
List<DocumentModel> alertsFrom(List<DocumentModel> docs) => docs
    .where((d) => d.expiryDate != null && d.daysUntilExpiry! <= upcomingDays)
    .toList()
  ..sort((a, b) => a.expiryDate!.compareTo(b.expiryDate!));

/// Avisos de vencimento no topo da tela inicial. Tocar abre o documento.
class ExpiryAlerts extends ConsumerStatefulWidget {
  const ExpiryAlerts({super.key});

  @override
  ConsumerState<ExpiryAlerts> createState() => _ExpiryAlertsState();
}

class _ExpiryAlertsState extends ConsumerState<ExpiryAlerts> {
  /// Além disso os avisos ficam recolhidos, para não esconder o acervo.
  static const _collapsedCount = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final docs = alertsFrom(ref.watch(expiringSoonProvider).valueOrNull ?? const []);
    if (docs.isEmpty) return const SizedBox.shrink();
    final names = {for (final w in ref.watch(weaponsProvider).valueOrNull ?? const []) w.id: w.name};
    final hidden = docs.length - _collapsedCount;
    final shown = _expanded || hidden <= 0 ? docs : docs.take(_collapsedCount);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          for (final doc in shown) _AlertTile(doc: doc, weaponName: names[doc.weaponId]),
          if (hidden > 0)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(_expanded ? 'Mostrar menos' : 'Ver mais $hidden aviso${hidden == 1 ? '' : 's'}'),
            ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  final DocumentModel doc;
  final String? weaponName;
  const _AlertTile({required this.doc, this.weaponName});

  static const _guidance =
      'Confira a renovação com o órgão que emitiu o documento ou com seu despachante.';

  @override
  Widget build(BuildContext context) {
    final urgent = doc.daysUntilExpiry! <= urgentDays;
    final color = urgent ? AppColors.statusUrgent : AppColors.statusWarning;
    final subject = [documentTitle(doc), ?weaponName].join(' - ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        color: urgent ? Color.alphaBlend(color.withValues(alpha: 0.12), AppColors.background) : AppColors.surface,
        borderColor: urgent ? color.withValues(alpha: 0.7) : AppColors.border,
        onTap: () => openDocument(context, doc, weaponName: weaponName),
        child: Row(
          children: [
            Icon(urgent ? Icons.warning_rounded : Icons.schedule_rounded, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: urgent ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    expiryPhraseWithDate(doc.expiryDate!),
                    style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  if (urgent) ...[
                    const SizedBox(height: 4),
                    const Text(_guidance, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary, size: 22),
          ],
        ),
      ),
    );
  }
}
