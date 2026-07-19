import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/ammo_entry.dart';
import '../../data/ammo_repository.dart';

final ammoRepositoryProvider = Provider<AmmoRepository>((_) => AmmoRepository());

final ammoBalancesProvider = FutureProvider<Map<String, int>>((ref) {
  ref.watch(ammoEntriesProvider);
  return ref.read(ammoRepositoryProvider).getBalances();
});

final ammoEntriesProvider =
    AsyncNotifierProvider<AmmoEntriesNotifier, List<AmmoEntry>>(AmmoEntriesNotifier.new);

class AmmoEntriesNotifier extends AsyncNotifier<List<AmmoEntry>> {
  late AmmoRepository _repo;

  @override
  Future<List<AmmoEntry>> build() async {
    _repo = ref.read(ammoRepositoryProvider);
    return _repo.getAll();
  }

  Future<void> add(AmmoEntry entry) async {
    await _repo.insert(entry);
    state = AsyncData(await _repo.getAll());
  }

  Future<void> remove(int id) async {
    await _repo.delete(id);
    state = AsyncData((state.valueOrNull ?? []).where((e) => e.id != id).toList());
  }
}
