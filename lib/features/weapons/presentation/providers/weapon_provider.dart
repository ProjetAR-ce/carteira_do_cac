import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/weapon_repository.dart';
import '../../../../core/utils/file_storage.dart';
import '../../../../core/widget/widget_service.dart';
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
    final id = await _repo.insert(weapon);
    final created = weapon.copyWith(id: id);
    state = AsyncData([created, ...state.valueOrNull ?? []]);
    WidgetService.sync();
  }

  Future<void> updateWeapon(Weapon weapon) async {
    final matches = (state.valueOrNull ?? []).where((w) => w.id == weapon.id);
    final old = matches.isEmpty ? null : matches.first;
    await _repo.update(weapon);
    state = AsyncData(
      (state.valueOrNull ?? []).map((w) => w.id == weapon.id ? weapon : w).toList(),
    );
    if (old?.photoPath != null && old!.photoPath != weapon.photoPath) {
      await FileStorage.deleteFile(old.photoPath);
    }
  }

  Future<void> remove(int id) async {
    final matches = (state.valueOrNull ?? []).where((w) => w.id == id);
    final removed = matches.isEmpty ? null : matches.first;
    await _repo.delete(id);
    state = AsyncData((state.valueOrNull ?? []).where((w) => w.id != id).toList());
    await FileStorage.deleteFile(removed?.photoPath);
    WidgetService.sync();
  }
}
