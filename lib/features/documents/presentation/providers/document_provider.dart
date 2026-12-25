import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/document_repository.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/utils/file_storage.dart';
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
    final created = doc.copyWith(id: await _repo.insert(doc));
    await _afterChange();
    return created;
  }

  Future<void> edit(DocumentModel doc) async {
    await _updateDocument(_repo, doc);
    await _afterChange();
  }

  Future<void> remove(int id) async {
    await _deleteDocument(_repo, id);
    await _afterChange();
  }

  Future<void> _afterChange() async {
    state = AsyncData(await _repo.getByWeapon(arg));
    refreshDocumentSummaries(ref);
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
    final created = doc.copyWith(id: await _repo.insert(doc));
    await _afterChange();
    return created;
  }

  Future<void> edit(DocumentModel doc) async {
    await _updateDocument(_repo, doc);
    await _afterChange();
  }

  Future<void> remove(int id) async {
    await _deleteDocument(_repo, id);
    await _afterChange();
  }

  Future<void> _afterChange() async {
    state = AsyncData(await _repo.getGeneral());
    refreshDocumentSummaries(ref);
  }
}

/// Grava a edição e só então apaga o anexo que ela substituiu.
Future<void> _updateDocument(DocumentRepository repo, DocumentModel doc) async {
  final old = await repo.getById(doc.id!);
  await repo.update(doc);
  if (old?.photoPath != doc.photoPath) await FileStorage.deleteFile(old?.photoPath);
}

Future<void> _deleteDocument(DocumentRepository repo, int id) async {
  final removed = await repo.getById(id);
  await repo.delete(id);
  await FileStorage.deleteFile(removed?.photoPath);
}

/// Atualiza as listas gerais de documentos e a agenda de avisos depois de
/// qualquer mudança em documentos.
void refreshDocumentSummaries(Ref ref) {
  ref.invalidate(allDocumentsProvider);
  ref.invalidate(expiringSoonProvider);
  unawaited(NotificationService.instance.rescheduleAll());
}

final allDocumentsProvider = FutureProvider<List<DocumentModel>>((ref) {
  return ref.read(documentRepositoryProvider).getAll();
});

/// Vencidos e a vencer nos próximos 90 dias.
final expiringSoonProvider = FutureProvider<List<DocumentModel>>((ref) {
  return ref.read(documentRepositoryProvider).getExpiringSoon(90);
});
