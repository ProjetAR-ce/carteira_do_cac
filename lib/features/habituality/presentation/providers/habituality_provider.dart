import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widget/widget_service.dart';
import '../../../../shared/models/habituality_entry.dart';
import '../../data/habituality_repository.dart';

final habitualityRepositoryProvider = Provider<HabitualityRepository>((_) => HabitualityRepository());

/// Anos que possuem registros (para o seletor), sempre incluindo o atual.
final habitualityYearsProvider = FutureProvider<List<int>>((ref) async {
  final years = await ref.watch(habitualityRepositoryProvider).getYears();
  final current = DateTime.now().year;
  if (!years.contains(current)) years.insert(0, current);
  return years;
});

final habitualityProvider =
    AsyncNotifierProviderFamily<HabitualityNotifier, List<HabitualityEntry>, int>(
        HabitualityNotifier.new);

class HabitualityNotifier extends FamilyAsyncNotifier<List<HabitualityEntry>, int> {
  late HabitualityRepository _repo;

  @override
  Future<List<HabitualityEntry>> build(int arg) async {
    _repo = ref.read(habitualityRepositoryProvider);
    return _repo.getByYear(arg);
  }

  Future<void> add(HabitualityEntry entry) async {
    await _repo.insert(entry);
    state = AsyncData(await _repo.getByYear(arg));
    ref.invalidate(habitualityYearsProvider);
    WidgetService.sync();
  }

  Future<void> remove(int id) async {
    await _repo.delete(id);
    state = AsyncData((state.valueOrNull ?? []).where((e) => e.id != id).toList());
    WidgetService.sync();
  }
}
