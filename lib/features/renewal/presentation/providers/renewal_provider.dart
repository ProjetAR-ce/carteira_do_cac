import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/models/renewal_models.dart';
import '../../data/renewal_repository.dart';

final renewalRepositoryProvider = Provider<RenewalRepository>((_) => RenewalRepository());

final renewalTasksProvider =
    AsyncNotifierProvider<RenewalTasksNotifier, List<RenewalTask>>(RenewalTasksNotifier.new);

class RenewalTasksNotifier extends AsyncNotifier<List<RenewalTask>> {
  late RenewalRepository _repo;

  @override
  Future<List<RenewalTask>> build() async {
    _repo = ref.read(renewalRepositoryProvider);
    return _repo.getTasks();
  }

  Future<void> toggle(RenewalTask task) async {
    await _repo.setDone(task.id!, !task.done);
    state = AsyncData(await _repo.getTasks());
  }

  Future<void> add(String title) async {
    await _repo.addTask(title);
    state = AsyncData(await _repo.getTasks());
  }

  Future<void> remove(int id) async {
    await _repo.deleteTask(id);
    state = AsyncData(await _repo.getTasks());
  }

  Future<void> reset() async {
    await _repo.resetTasks();
    state = AsyncData(await _repo.getTasks());
  }
}

final renewalContactsProvider =
    AsyncNotifierProvider<RenewalContactsNotifier, List<RenewalContact>>(RenewalContactsNotifier.new);

class RenewalContactsNotifier extends AsyncNotifier<List<RenewalContact>> {
  late RenewalRepository _repo;

  @override
  Future<List<RenewalContact>> build() async {
    _repo = ref.read(renewalRepositoryProvider);
    return _repo.getContacts();
  }

  Future<void> add(RenewalContact contact) async {
    await _repo.insertContact(contact);
    state = AsyncData(await _repo.getContacts());
  }

  Future<void> remove(int id) async {
    await _repo.deleteContact(id);
    state = AsyncData((state.valueOrNull ?? []).where((c) => c.id != id).toList());
  }
}
