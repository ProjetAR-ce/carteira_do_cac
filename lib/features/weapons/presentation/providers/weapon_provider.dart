import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/weapon_repository.dart';
import '../../../documents/presentation/providers/document_provider.dart';
import '../../../../core/utils/file_storage.dart';
import '../../../../shared/models/weapon.dart';

final weaponRepositoryProvider = Provider<WeaponRepository>((_) => WeaponRepository());

final weaponsProvider = AsyncNotifierProvider<WeaponsNotifier, List<Weapon>>(WeaponsNotifier.new);

class WeaponsNotifier extends AsyncNotifier<List<Weapon>> {
  late WeaponRepository _repo;

  @override
  Future<List<Weapon>> build() async {
    _repo = ref.read(weaponRepositoryProvider);
    return _repo.getAll();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.getAll);
  }

  Future<void> add(Weapon weapon) async {
    await _repo.insert(weapon);
    state = AsyncData(await _repo.getAll());
  }

  Future<void> updateWeapon(Weapon weapon) async {
    final old = await _repo.getById(weapon.id!);
    await _repo.update(weapon);
    state = AsyncData(await _repo.getAll());
    if (old?.photoPath != weapon.photoPath) await FileStorage.deleteFile(old?.photoPath);
  }

  /// Exclui a arma, os documentos dela, os anexos de todos e os avisos.
  Future<void> remove(int id) async {
    final removed = await _repo.getById(id);
    final documents = await ref.read(documentRepositoryProvider).getByWeapon(id);
    await _repo.delete(id);
    state = AsyncData(await _repo.getAll());
    ref.invalidate(weaponDocumentsProvider(id));
    refreshDocumentSummaries(ref);
    await FileStorage.deleteFile(removed?.photoPath);
    for (final doc in documents) {
      await FileStorage.deleteFile(doc.photoPath);
    }
  }
}
