import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/utils/data_changes.dart';
import '../../../ammo/presentation/providers/ammo_provider.dart';
import '../../../documents/presentation/providers/document_provider.dart';
import '../../../habituality/presentation/providers/habituality_provider.dart';
import '../../../renewal/presentation/providers/renewal_provider.dart';
import '../../../weapons/presentation/providers/weapon_provider.dart';
import '../../data/backup_status_service.dart';

/// Situação do backup, recalculada sempre que os dados mudam.
final backupStatusProvider = FutureProvider<BackupStatus>((ref) {
  DataChanges.instance.addListener(ref.invalidateSelf);
  ref.onDispose(() => DataChanges.instance.removeListener(ref.invalidateSelf));
  return BackupStatusService.instance.status();
});

/// Recarrega todas as listas depois de restaurar ou apagar o acervo.
void refreshAllData(WidgetRef ref) {
  ref.invalidate(weaponsProvider);
  ref.invalidate(weaponDocumentsProvider);
  ref.invalidate(generalDocumentsProvider);
  ref.invalidate(allDocumentsProvider);
  ref.invalidate(expiringSoonProvider);
  ref.invalidate(ammoEntriesProvider);
  ref.invalidate(habitualityYearsProvider);
  ref.invalidate(habitualityProvider);
  ref.invalidate(renewalTasksProvider);
  ref.invalidate(renewalContactsProvider);
  ref.invalidate(backupStatusProvider);
}
