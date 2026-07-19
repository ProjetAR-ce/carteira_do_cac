import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/document_repository.dart';
import '../../../../core/utils/file_storage.dart';
import '../../../../core/widget/widget_service.dart';
import '../../../../shared/models/document_model.dart';

final documentRepositoryProvider = Provider<DocumentRepository>((_) => DocumentRepository());

final weaponDocumentsProvider =
    AsyncNotifierProviderFamily<WeaponDocumentsNotifier, List<DocumentModel>, int>(
        WeaponDocumentsNotifier.new);

class WeaponDocumentsNotifier extends FamilyAsyncNotifier<List<DocumentModel>, int> {
  late DocumentRepository _repo;

  @override
  Future<List<DocumentModel>> build(int arg) async {
    _repo = ref.read(documentRepositoryProvider);
    return _repo.getByWeapon(arg);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _repo.getByWeapon(arg));
  }

  Future<DocumentModel> add(DocumentModel doc) async {
    final id = await _repo.insert(doc);
    final created = doc.copyWith(id: id);
    state = AsyncData([created, ...state.valueOrNull ?? []]);
    WidgetService.sync();
    return created;
  }

  Future<void> edit(DocumentModel doc) async {
    final matches = (state.valueOrNull ?? []).where((d) => d.id == doc.id);
    final old = matches.isEmpty ? null : matches.first;
    await _repo.update(doc);
    state = AsyncData((state.valueOrNull ?? []).map((d) => d.id == doc.id ? doc : d).toList());
    if (old?.photoPath != null && old!.photoPath != doc.photoPath) {
      await FileStorage.deleteFile(old.photoPath);
    }
    WidgetService.sync();
  }

  Future<void> remove(int id) async {
    final matches = (state.valueOrNull ?? []).where((d) => d.id == id);
    final removed = matches.isEmpty ? null : matches.first;
    await _repo.delete(id);
    state = AsyncData((state.valueOrNull ?? []).where((d) => d.id != id).toList());
    await FileStorage.deleteFile(removed?.photoPath);
    WidgetService.sync();
  }
}

final generalDocumentsProvider =
    AsyncNotifierProvider<GeneralDocumentsNotifier, List<DocumentModel>>(
        GeneralDocumentsNotifier.new);

class GeneralDocumentsNotifier extends AsyncNotifier<List<DocumentModel>> {
  late DocumentRepository _repo;

  @override
  Future<List<DocumentModel>> build() async {
    _repo = ref.read(documentRepositoryProvider);
    return _repo.getGeneral();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_repo.getGeneral);
  }

  Future<DocumentModel> add(DocumentModel doc) async {
    final id = await _repo.insert(doc);
    final created = doc.copyWith(id: id);
    state = AsyncData([created, ...state.valueOrNull ?? []]);
    WidgetService.sync();
    return created;
  }

  Future<void> edit(DocumentModel doc) async {
    final matches = (state.valueOrNull ?? []).where((d) => d.id == doc.id);
    final old = matches.isEmpty ? null : matches.first;
    await _repo.update(doc);
    state = AsyncData((state.valueOrNull ?? []).map((d) => d.id == doc.id ? doc : d).toList());
    if (old?.photoPath != null && old!.photoPath != doc.photoPath) {
      await FileStorage.deleteFile(old.photoPath);
    }
    WidgetService.sync();
  }

  Future<void> remove(int id) async {
    final matches = (state.valueOrNull ?? []).where((d) => d.id == id);
    final removed = matches.isEmpty ? null : matches.first;
    await _repo.delete(id);
    state = AsyncData((state.valueOrNull ?? []).where((d) => d.id != id).toList());
    await FileStorage.deleteFile(removed?.photoPath);
    WidgetService.sync();
  }
}

final allDocumentsProvider = FutureProvider<List<DocumentModel>>((ref) {
  return ref.read(documentRepositoryProvider).getAll();
});

final expiringSoonProvider = FutureProvider<List<DocumentModel>>((ref) {
  return ref.read(documentRepositoryProvider).getExpiringSoon(90);
});
