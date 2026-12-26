import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/document_model.dart';
import '../../../../shared/models/weapon.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/widgets/weapon_type_art.dart';
import '../../../documents/presentation/providers/document_provider.dart';
import '../../../weapons/presentation/weapon_detail_screen.dart';

/// Grade de armas no estilo "carteira digital": tudo visível de uma vez.
class WeaponGrid extends StatelessWidget {
  final List<Weapon> weapons;
  const WeaponGrid({super.key, required this.weapons});

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: weapons.length,
      // Colunas pelo espaço disponível: 2 no celular, 3 em tela larga. Com a
      // fonte do sistema aumentada, uma coluna só, e a altura acompanha.
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: scale > 1.3 ? 420 : 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 124 + 72 * (scale < 1 ? 1 : scale),
      ),
      itemBuilder: (_, i) => _WeaponCard(weapon: weapons[i]),
    );
  }
}

class _WeaponCard extends ConsumerWidget {
  final Weapon weapon;
  const _WeaponCard({required this.weapon});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(weaponDocumentsProvider(weapon.id!)).valueOrNull ?? [];
    final status = worstStatus(docs);
    final calm = status == ExpiryStatus.ok || status == ExpiryStatus.noExpiry;
    final art = WeaponTypeArt(type: WeaponType.fromString(weapon.type), padding: 12, showLabel: true);

    return Material(
      color: AppColors.surfaceCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: calm ? AppColors.border : status.color.withValues(alpha: 0.6),
          width: calm ? 1 : 1.5,
        ),
      ),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => WeaponDetailScreen(weapon: weapon)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ExcludeSemantics(
                child: weapon.photoPath != null
                    ? Image.file(
                        File(weapon.photoPath!),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        cacheWidth: 800,
                        errorBuilder: (_, _, _) => art,
                      )
                    : art,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weapon.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  Text(
                    '${weapon.caliber} · ${docs.length} doc${docs.length != 1 ? 's' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  if (docs.isEmpty)
                    // Mesma altura do selo, para os cartões vizinhos alinharem.
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 2.5),
                      child: Text(
                        'Sem documentos',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.textDisabled, fontSize: 12),
                      ),
                    )
                  else
                    StatusBadge(status: status, compact: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// O vencimento mais preocupante entre os documentos. Sem nenhuma data
/// cadastrada não há como dizer "Em dia".
ExpiryStatus worstStatus(List<DocumentModel> docs) {
  const fromWorst = [
    ExpiryStatus.expired,
    ExpiryStatus.urgent,
    ExpiryStatus.alert,
    ExpiryStatus.warning,
    ExpiryStatus.ok,
  ];
  final statuses = docs.map((d) => d.expiryStatus).toSet();
  return fromWorst.firstWhere(statuses.contains, orElse: () => ExpiryStatus.noExpiry);
}
