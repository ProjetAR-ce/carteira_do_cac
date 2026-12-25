import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:carteira_cac/core/utils/file_storage.dart';
import 'package:carteira_cac/features/backup/data/backup_codec.dart';
import 'package:carteira_cac/features/backup/data/backup_service.dart';
import 'package:carteira_cac/features/backup/data/backup_status_service.dart';
import 'package:carteira_cac/features/backup/data/backup_store.dart';
import 'package:carteira_cac/features/backup/data/backup_tables.dart';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _MemoryStore implements BackupStore {
  BackupRows rows;
  bool failOnWrite = false;
  _MemoryStore([BackupRows? rows]) : rows = rows ?? {for (final t in BackupTables.names) t: []};

  @override
  Future<BackupRows> readAll() async => rows;

  @override
  Future<void> replaceAll(BackupRows tables) async {
    if (failOnWrite) throw StateError('banco recusou');
    rows = {...rows, ...tables};
  }
}

/// Um "aparelho": pastas e banco próprios.
class _Device {
  final Directory root;
  final _MemoryStore store;
  late final BackupStatusService status;
  late final BackupService service;

  _Device(Directory parent, String name, [BackupRows? rows])
      : root = Directory(p.join(parent.path, name))..createSync(),
        store = _MemoryStore(rows) {
    photos.createSync();
    Directory(p.join(root.path, 'tmp')).createSync();
    status = BackupStatusService(store: store, directory: () async => root);
    service = BackupService(
      store: store,
      photosDir: () async => photos,
      tempDir: () async => Directory(p.join(root.path, 'tmp')),
      statusService: status,
      iterations: 1000,
    );
  }

  Directory get photos => Directory(p.join(root.path, 'photos'));

  List<String> get photoNames => photos.listSync().map((f) => p.basename(f.path)).toList()..sort();

  Uint8List bytesOf(String table, int index) =>
      File(p.join(photos.path, store.rows[table]![index]['photo_path'] as String)).readAsBytesSync();
}

const _created = '2026-01-02T03:04:05.000';
const _password = 'senha-çã-123';

BackupRows _sampleRows({String? weaponPhoto, String? pdf}) => {
      'weapons': [
        {
          'id': 3, 'name': 'Taurus', 'brand': 'Taurus', 'caliber': '9mm', 'serial_number': 'ABC',
          'sigma_number': null, 'type': 'pistola', 'photo_path': weaponPhoto, 'notes': 'açúcar',
          'created_at': _created,
        },
      ],
      'documents': [
        {
          'id': 8, 'weapon_id': 3, 'type': 'CRAF', 'title': 'CRAF', 'issue_date': null,
          'expiry_date': '2027-01-01T00:00:00.000', 'photo_path': pdf, 'notes': null, 'created_at': _created,
        },
        {
          'id': 9, 'weapon_id': null, 'type': 'CR', 'title': 'CR', 'issue_date': null,
          'expiry_date': null, 'photo_path': null, 'notes': null, 'created_at': _created,
        },
      ],
      'habituality': [
        {
          'id': 1, 'date': _created, 'activity': 'TREINO', 'club': 'Clube', 'caliber': null,
          'shots': 50, 'notes': null, 'created_at': _created,
        },
      ],
      'ammo_entries': [
        {
          'id': 1, 'date': _created, 'caliber': '9mm', 'quantity': 100, 'entry_type': 'COMPRA',
          'notes': null, 'created_at': _created,
        },
      ],
      'renewal_contacts': [
        {
          'id': 1, 'name': 'Fulano', 'role': 'CLUBE', 'phone': null, 'notes': null,
          'created_at': _created,
        },
      ],
      'renewal_tasks': [
        {'id': 1, 'title': 'Meu item', 'done': 1, 'sort': 0},
      ],
    };

BackupRows _withoutPhotos(BackupRows rows) => {
      for (final MapEntry(:key, :value) in rows.entries)
        key: [
          for (final row in value) {...row}..remove('photo_path'),
        ],
    };

/// Gera um arquivo como a versão 1.0.4 gerava.
File _legacyBackup(Directory dir, String password, Map<String, Object?> tables, Map<String, List<int>> files) {
  final salt = List.generate(16, (i) => i);
  final iv = List.generate(16, (i) => 100 + i);
  var key = sha256.convert(utf8.encode(password) + salt).bytes;
  for (var i = 0; i < 20000; i++) {
    key = sha256.convert(key + salt).bytes;
  }
  final payload = jsonEncode({
    'magic': 'CACBKP1',
    'version': 1,
    'created_at': '2026-05-06T07:08:09.000',
    'tables': tables,
    'files': {for (final f in files.entries) f.key: base64Encode(f.value)},
  });
  final cipher = enc.Encrypter(enc.AES(enc.Key(Uint8List.fromList(key)), mode: enc.AESMode.cbc))
      .encryptBytes(utf8.encode(payload), iv: enc.IV(Uint8List.fromList(iv)));
  return File(p.join(dir.path, 'antigo.cacbkp'))
    ..writeAsBytesSync([...ascii.encode('CACBKP1'), ...salt, ...iv, ...cipher.bytes]);
}

Matcher _backupError(String text) =>
    throwsA(isA<BackupException>().having((e) => e.message, 'message', contains(text)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;
  late _Device old;
  final photoBytes = List.generate(300001, (i) => Random(i).nextInt(256));
  final pdfBytes = utf8.encode('%PDF-1.4 conteúdo');

  setUp(() {
    root = Directory.systemTemp.createTempSync('cac_backup_test');
    old = _Device(root, 'antigo');
    File(p.join(old.photos.path, 'foto.jpg')).writeAsBytesSync(photoBytes);
    File(p.join(old.photos.path, 'craf.pdf')).writeAsBytesSync(pdfBytes);
    old.store.rows = _sampleRows(
      // Um caminho absoluto de outra instalação (1.0.4 no iPhone) e um nome.
      weaponPhoto: '/var/mobile/Containers/Data/Application/ANTIGO/Documents/photos/foto.jpg',
      pdf: 'craf.pdf',
    );
  });
  tearDown(() => root.deleteSync(recursive: true));

  test('PBKDF2-HMAC-SHA256 confere com os vetores conhecidos', () {
    String hex(List<int> b) => b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    expect(hex(BackupCodec.pbkdf2(utf8.encode('password'), utf8.encode('salt'), 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(hex(BackupCodec.pbkdf2(utf8.encode('password'), utf8.encode('salt'), 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
  });

  test('exporta, apaga tudo e restaura em outro aparelho com registros e anexos iguais', () async {
    final progress = <int>[];
    final backup = await old.service.create(_password, onProgress: (done, _) => progress.add(done));
    expect(backup.attachments, 2);
    expect(backup.missingAttachments, 0);
    expect(progress, [1, 2]);
    final copy = await backup.file.copy(p.join(root.path, 'guardado.cacbkp'));
    final original = old.store.rows;
    await old.service.discard(backup);
    expect(backup.file.existsSync(), isFalse);
    old.root.deleteSync(recursive: true);

    final novo = _Device(root, 'novo');
    final prepared = await novo.service.prepareRestore(copy, _password);
    expect(novo.store.rows['weapons'], isEmpty, reason: 'preparar não grava');
    expect(prepared.content.missingFiles, 0);
    await novo.service.commitRestore(prepared);

    expect(_withoutPhotos(novo.store.rows), _withoutPhotos(original));
    expect(novo.bytesOf('weapons', 0), photoBytes);
    expect(novo.bytesOf('documents', 0), pdfBytes);
    expect(FileStorage.isPdf(novo.store.rows['documents']![0]['photo_path'] as String), isTrue);
    expect(novo.photoNames, hasLength(2));
    expect(prepared.stageDir.existsSync(), isFalse);

    final status = await novo.status.status();
    expect(status.lastBackupAt, isNotNull);
    expect(status.hasChangesSinceBackup, isFalse);
  });

  test('o backup cobre todas as tabelas criadas no banco, coluna por coluna', () {
    final source = File('lib/core/database/database_helper.dart').readAsStringSync();
    final created = <String, Set<String>>{};
    for (final m in RegExp(r'CREATE TABLE (\w+) \((.*?)\n\s*\)\s*\n', dotAll: true).allMatches(source)) {
      if (m[1] == 'documents_new') continue;
      created[m[1]!] = {
        for (final line in m[2]!.split('\n'))
          if (RegExp(r'^\s*([a-z_]+) (INTEGER|TEXT)').firstMatch(line) case final c?) c[1]!,
      };
    }
    expect(created, {for (final t in BackupTables.names) t: BackupTables.columnsOf(t).toSet()});
  });

  test('restaurar por cima troca o acervo e remove os anexos antigos', () async {
    final backup = await old.service.create(_password);
    final other = _Device(root, 'outro', _sampleRows(weaponPhoto: 'foto.jpg'));
    File(p.join(other.photos.path, 'foto.jpg')).writeAsStringSync('foto do outro acervo');
    await other.service.commitRestore(await other.service.prepareRestore(backup.file, _password));
    expect(other.photoNames, isNot(contains('foto.jpg')));
    expect(other.bytesOf('weapons', 0), photoBytes);
  });

  test('se o banco recusar, o acervo atual fica intacto', () async {
    final backup = await old.service.create(_password);
    final other = _Device(root, 'outro', _sampleRows(weaponPhoto: 'minha.jpg'));
    File(p.join(other.photos.path, 'minha.jpg')).writeAsStringSync('minha');
    final before = other.store.rows;
    other.store.failOnWrite = true;
    final prepared = await other.service.prepareRestore(backup.file, _password);
    await expectLater(other.service.commitRestore(prepared), _backupError('não foram alterados'));
    expect(other.store.rows, before);
    expect(other.photoNames, ['minha.jpg']);
    expect(prepared.stageDir.existsSync(), isFalse);
  });

  test('senha errada, arquivo cortado, alterado ou com sobra são recusados', () async {
    final backup = await old.service.create(_password);
    final good = backup.file.readAsBytesSync();
    await expectLater(old.service.prepareRestore(backup.file, 'outra-senha'), _backupError('Senha incorreta'));

    final flipped = Uint8List.fromList(good)..[good.length - 200] ^= 1;
    for (final bad in [good.sublist(0, good.length - 40), good.sublist(0, 20), flipped, [...good, 0]]) {
      final file = File(p.join(root.path, 'ruim.cacbkp'))..writeAsBytesSync(bad);
      await expectLater(old.service.prepareRestore(file, _password), _backupError('danificado'));
    }
    expect(old.photoNames, ['craf.pdf', 'foto.jpg']);
  });

  test('arquivo que não é backup e formato ou esquema mais novo têm mensagem própria', () async {
    final file = File(p.join(root.path, 'x.bin'))..writeAsStringSync('qualquer coisa');
    await expectLater(old.service.checkFile(file), _backupError('não é um backup'));
    file.writeAsStringSync('CACBKP3......');
    await expectLater(old.service.checkFile(file), _backupError('mais nova'));

    BackupCodec.write(
      out: file,
      password: _password,
      tables: _sampleRows(),
      files: const {},
      missingFiles: 0,
      schemaVersion: 99,
      iterations: 1000,
    );
    await expectLater(old.service.prepareRestore(file, _password), _backupError('mais nova'));
  });

  test('avisa quando falta anexo e guarda o registro mesmo assim', () async {
    File(p.join(old.photos.path, 'craf.pdf')).deleteSync();
    final backup = await old.service.create(_password);
    expect(backup.missingAttachments, 1);
    final prepared = await old.service.prepareRestore(backup.file, _password);
    expect(prepared.content.missingFiles, 1);
    expect(prepared.documents, 2);
    await old.service.cancelRestore(prepared);
  });

  test('senha curta não cria backup', () {
    expect(old.service.create('1234567'), _backupError('8 caracteres'));
  });

  group('formato antigo (1.0.4)', () {
    test('restaura registros e anexos, com senha de 6 caracteres', () async {
      final rows = _sampleRows(weaponPhoto: 'foto.jpg', pdf: 'craf.pdf');
      rows['renewal_tasks']!.first['title'] = 'Requerimento de renovação (SisGCorp)';
      final file = _legacyBackup(root, '123456', rows, {'foto.jpg': photoBytes, 'craf.pdf': pdfBytes});
      final novo = _Device(root, 'novo');
      final prepared = await novo.service.prepareRestore(file, '123456');
      expect(prepared.content.createdAt, DateTime(2026, 5, 6, 7, 8, 9));
      await novo.service.commitRestore(prepared);
      expect(novo.bytesOf('weapons', 0), photoBytes);
      expect(novo.bytesOf('documents', 0), pdfBytes);
      for (final table in BackupTables.names.where((t) => t != 'renewal_tasks')) {
        expect(_withoutPhotos(novo.store.rows)[table], _withoutPhotos(rows)[table]);
      }
      expect(novo.store.rows['renewal_tasks']!.first['title'], contains('Portal da Polícia Federal'));
      expect(novo.store.rows['renewal_tasks']!.first['done'], 1);
    });

    test('senha errada', () async {
      final file = _legacyBackup(root, '123456', _sampleRows(), {});
      await expectLater(old.service.prepareRestore(file, '654321'), _backupError('Senha incorreta'));
    });

    test('nome de anexo malicioso não escreve fora da pasta', () async {
      const evil = '../../fora.jpg';
      final file = _legacyBackup(root, '123456', _sampleRows(weaponPhoto: evil), {
        evil: [1, 2, 3],
        r'..\..\tambem.sh;rm': [4],
      });
      final novo = _Device(root, 'novo');
      await novo.service.commitRestore(await novo.service.prepareRestore(file, '123456'));
      expect(novo.bytesOf('weapons', 0), [1, 2, 3]);
      final outside = root
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('fora') || f.path.contains('tambem'));
      expect(outside, isEmpty);
    });

    test('conteúdo inválido é recusado antes de tocar nos dados', () async {
      for (final broken in <Map<String, Object?>>[
        {'weapons': [], 'documents': [{'type': 'CR'}]},
        {'weapons': 'x', 'documents': []},
        {..._sampleRows(), 'habituality': [{..._sampleRows()['habituality']!.first, 'date': 'ontem'}]},
      ]) {
        final file = _legacyBackup(root, '123456', broken, {});
        await expectLater(old.service.prepareRestore(file, '123456'), _backupError('danificado'));
      }
    });
  });

  group('caminho das fotos', () {
    test('nome novo, absoluto antigo e absoluto ainda válido', () {
      final photos = old.photos.path;
      expect(FileStorage.resolve('foto.jpg', photos), p.join(photos, 'foto.jpg'));
      expect(FileStorage.resolve('/antigo/Documents/photos/foto.jpg', photos), p.join(photos, 'foto.jpg'));
      final elsewhere = File(p.join(root.path, 'solta.jpg'))..writeAsStringSync('x');
      expect(FileStorage.resolve(elsewhere.path, photos), elsewhere.path);
      expect(FileStorage.resolve(null, photos), isNull);
      expect(FileStorage.resolve('..', photos), isNull);
    });

    test('grava só o nome e volta ao mesmo caminho', () {
      final photos = old.photos.path;
      final path = p.join(photos, 'foto.jpg');
      expect(FileStorage.toStored(path, photos), 'foto.jpg');
      expect(FileStorage.resolve(FileStorage.toStored(path, photos), photos), path);
    });
  });

  group('situação do backup', () {
    final now = DateTime(2026, 12, 25, 10);
    BackupStatus evaluate({
      bool hasData = true,
      DateTime? last,
      String? lastFingerprint,
      DateTime? snoozed,
    }) =>
        BackupStatusService.evaluate(
          hasData: hasData,
          fingerprint: 'atual',
          lastBackupAt: last,
          lastFingerprint: lastFingerprint,
          snoozedUntil: snoozed,
          now: now,
        );

    test('lembra após o primeiro cadastro, mas não com o app vazio', () {
      expect(evaluate().shouldRemind, isTrue);
      expect(evaluate(hasData: false).shouldRemind, isFalse);
      expect(BackupStatusService.hasUserData({'renewal_tasks': [{'title': 'x'}], 'weapons': []}), isFalse);
    });

    test('lembra quando mudou, com um dia de folga e respeitando o adiamento', () {
      final lastWeek = now.subtract(const Duration(days: 7));
      expect(evaluate(last: lastWeek, lastFingerprint: 'atual').shouldRemind, isFalse);
      expect(evaluate(last: lastWeek, lastFingerprint: 'outro').shouldRemind, isTrue);
      final recent = evaluate(last: now.subtract(const Duration(hours: 2)), lastFingerprint: 'outro');
      expect(recent.hasChangesSinceBackup, isTrue);
      expect(recent.shouldRemind, isFalse);
      expect(evaluate(snoozed: now.add(const Duration(days: 1))).shouldRemind, isFalse);
      expect(evaluate(snoozed: now.subtract(const Duration(days: 1))).shouldRemind, isTrue);
    });

    test('criar sem guardar não conta; guardar conta; mudar depois aparece', () async {
      final backup = await old.service.create(_password);
      expect((await old.status.status()).lastBackupAt, isNull);
      await old.service.markSaved(backup);
      expect((await old.status.status()).hasChangesSinceBackup, isFalse);
      old.store.rows = {...old.store.rows, 'documents': []};
      expect((await old.status.status()).hasChangesSinceBackup, isTrue);
      await old.status.snooze();
      expect((await old.status.status()).lastBackupAt, isNotNull);
    });
  });
}
