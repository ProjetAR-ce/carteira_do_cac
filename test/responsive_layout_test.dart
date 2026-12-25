import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:carteira_cac/core/theme/app_theme.dart';
import 'package:carteira_cac/shared/models/document_model.dart';
import 'package:carteira_cac/features/backup/data/backup_status_service.dart';
import 'package:carteira_cac/features/backup/presentation/providers/backup_provider.dart';
import 'package:carteira_cac/features/sponsors/presentation/sponsor_banner.dart';
import 'package:carteira_cac/shared/widgets/app_card.dart';
import 'package:carteira_cac/shared/widgets/responsive_body.dart';
import 'package:carteira_cac/shared/models/habituality_entry.dart';
import 'package:carteira_cac/shared/models/weapon.dart';
import 'package:carteira_cac/features/gallery/presentation/document_gallery_screen.dart';
import 'package:carteira_cac/features/dashboard/presentation/dashboard_screen.dart';
import 'package:carteira_cac/features/dashboard/presentation/widgets/app_drawer.dart';
import 'package:carteira_cac/features/documents/presentation/add_document_screen.dart';
import 'package:carteira_cac/features/documents/presentation/providers/document_provider.dart';
import 'package:carteira_cac/features/habituality/presentation/habituality_screen.dart';
import 'package:carteira_cac/features/legal/data/legal_texts.dart';
import 'package:carteira_cac/features/habituality/presentation/providers/habituality_provider.dart';
import 'package:carteira_cac/features/weapons/presentation/add_weapon_screen.dart';
import 'package:carteira_cac/features/weapons/presentation/providers/weapon_provider.dart';
import 'package:carteira_cac/features/weapons/presentation/weapon_detail_screen.dart';
import 'package:carteira_cac/features/about/presentation/privacy_policy_screen.dart';

/// Tamanhos de tela cobertos: do celular pequeno ao tablet deitado. O teste
/// falha sozinho se algo estourar o espaço (RenderFlex overflow) ou se um
/// widget não couber — que é justamente o "um em cima do outro" reclamado.
const _sizes = <String, Size>{
  'celular pequeno': Size(320, 640),
  'celular comum': Size(360, 800),
  'celular grande': Size(412, 915),
  'tablet 7"': Size(600, 960),
  'tablet 10"': Size(800, 1280),
  'tablet deitado': Size(1280, 800),
};

final _weapons = [
  Weapon(
    id: 1,
    name: 'Pistola Taurus',
    brand: 'Taurus',
    caliber: '9mm',
    serialNumber: 'ABC123',
    type: 'pistola',
    createdAt: DateTime(2026, 1, 1),
  ),
  Weapon(
    id: 2,
    name: 'Revólver com nome bem comprido para testar',
    brand: 'Rossi',
    caliber: '.38 SPL',
    serialNumber: 'XYZ987',
    type: 'revolver',
    createdAt: DateTime(2026, 2, 1),
  ),
];

DocumentModel _doc({
  int id = 1,
  int? weaponId,
  String type = 'CR',
  String title = 'Certificado de Registro',
  int? expiresInDays = 40,
}) =>
    DocumentModel(
      id: id,
      weaponId: weaponId,
      type: type,
      title: title,
      expiryDate: expiresInDays == null ? null : DateTime.now().add(Duration(days: expiresInDays)),
      photoPath: null,
      createdAt: DateTime(2026, 1, 1),
    );

final _generalDocs = [
  _doc(),
  // Documento vencendo em 3 dias: liga o alerta vermelho do topo do painel.
  _doc(id: 2, type: 'CERT_CLUBE', title: 'Documento Pessoal (RG/CNH)', expiresInDays: 3),
];

final _weaponDocs = [
  _doc(id: 3, weaponId: 1, type: 'CRAF', title: 'CRAF'),
  _doc(id: 4, weaponId: 1, type: 'GUIA_TRAFEGO', title: 'Guias', expiresInDays: null),
];

class _NoWeapons extends WeaponsNotifier {
  @override
  Future<List<Weapon>> build() async => [];
}

class _NoDocs extends GeneralDocumentsNotifier {
  @override
  Future<List<DocumentModel>> build() async => [];
}

class _FakeWeapons extends WeaponsNotifier {
  @override
  Future<List<Weapon>> build() async => _weapons;
}

class _FakeGeneralDocs extends GeneralDocumentsNotifier {
  @override
  Future<List<DocumentModel>> build() async => _generalDocs;
}

class _FakeWeaponDocs extends WeaponDocumentsNotifier {
  @override
  Future<List<DocumentModel>> build(int arg) async => _weaponDocs;
}

class _FakeHabituality extends HabitualityNotifier {
  @override
  Future<List<HabitualityEntry>> build(int arg) async => [
        HabitualityEntry(
          id: 1,
          date: DateTime(arg, 3, 12, 17, 30),
          activity: 'TREINO',
          club: 'Clube de Tiro Municipal de Fortaleza',
          caliber: 'Pistola 380',
          shots: 0,
          createdAt: DateTime(arg, 3, 12),
        ),
      ];
}

List<Override> get _overrides => [
      weaponsProvider.overrideWith(_FakeWeapons.new),
      generalDocumentsProvider.overrideWith(_FakeGeneralDocs.new),
      weaponDocumentsProvider.overrideWith(_FakeWeaponDocs.new),
      habitualityProvider.overrideWith(_FakeHabituality.new),
      expiringSoonProvider.overrideWith((ref) async => [..._generalDocs, ..._weaponDocs]),
      allDocumentsProvider.overrideWith((ref) async => [..._generalDocs, ..._weaponDocs]),
      backupStatusProvider.overrideWith((ref) async => const BackupStatus(hasData: true, shouldRemind: true)),
      habitualityYearsProvider.overrideWith((ref) async => [DateTime.now().year, 2025]),
    ];

Future<void> _pump(
  WidgetTester tester,
  Widget screen,
  Size size, {
  double textScale = 1,
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [..._overrides, ...extra],
    child: MaterialApp(
      theme: AppTheme.dark,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: screen,
    ),
  ));
  // Duas passadas: a primeira mostra o loading dos providers, a segunda já
  // tem os dados. Sem pumpAndSettle porque o indicador de progresso e as
  // animações de entrada nunca "assentam" sozinhos.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  group('tela larga (tablet 1280x800)', () {
    testWidgets('conteúdo centralizado, sem esticar de ponta a ponta', (tester) async {
      await _pump(tester, const DashboardScreen(), const Size(1280, 800));

      final grid = tester.getRect(find.byType(GridView).first);
      // Não ocupa a tela toda...
      expect(grid.width, lessThanOrEqualTo(ResponsiveBody.maxContentWidth));
      // ...e a sobra fica igual dos dois lados (nada jogado num canto).
      expect((grid.left - (1280 - grid.right)).abs(), lessThan(2));

      // Com mais espaço o grid ganha colunas (3 em vez de 2) em vez de
      // inflar os cards: o passo entre um card e o vizinho continua na
      // ordem de grandeza de um celular, não o dobro.
      final primeiro = tester.getRect(find.text('Pistola Taurus')).left;
      final segundo = tester.getRect(find.textContaining('Revólver com')).left;
      expect(segundo - primeiro, lessThan(220));
    });

    testWidgets('formulário não vira uma linha de texto gigante', (tester) async {
      await _pump(tester, const AddDocumentScreen(), const Size(1280, 800));
      final campo = tester.getRect(find.byType(TextFormField).first);
      expect(campo.width, lessThanOrEqualTo(ResponsiveBody.maxContentWidth));
      expect((campo.left - (1280 - campo.right)).abs(), lessThan(2));
    });
  });

  group('fonte do sistema a 200%', () {
    final telas = <String, Widget Function()>{
      'tela inicial': () => const DashboardScreen(),
      'detalhe da arma': () => WeaponDetailScreen(weapon: _weapons.last),
      'nova arma': () => const AddWeaponScreen(),
      'novo documento da arma': () => const AddDocumentScreen(weaponId: 1, weaponName: 'Pistola Taurus'),
      'lembrete de frequências': () => const HabitualityScreen(),
      'galeria de documentos': () => const DocumentGalleryScreen(),
      'menu lateral': () => const AppDrawer(),
    };
    for (final MapEntry(key: nome, value: tela) in telas.entries) {
      for (final size in const [Size(320, 640), Size(412, 915), Size(800, 360)]) {
        testWidgets('$nome em ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
          await _pump(tester, tela(), size, textScale: 2);
          final lista = find.byType(CustomScrollView);
          if (lista.evaluate().isNotEmpty) {
            await tester.drag(lista.first, const Offset(0, -3000));
            await tester.pump(const Duration(milliseconds: 700));
          }
        });
      }
    }

    testWidgets('folha de registro de frequência', (tester) async {
      await _pump(tester, const HabitualityScreen(), const Size(320, 640), textScale: 2);
      await tester.tap(find.text('Registrar'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar ida ao clube'), findsOneWidget);
    });
  });

  group('tela inicial', () {
    testWidgets('primeiro uso orienta, oferece restaurar e ocupa a largura toda', (tester) async {
      await _pump(tester, const DashboardScreen(), const Size(360, 1600), extra: [
        weaponsProvider.overrideWith(_NoWeapons.new),
        generalDocumentsProvider.overrideWith(_NoDocs.new),
        expiringSoonProvider.overrideWith((ref) async => []),
        backupStatusProvider.overrideWith((ref) async => const BackupStatus()),
      ]);
      expect(find.text('Comece por aqui'), findsOneWidget);
      expect(find.text('Já usava o app? Restaurar backup'), findsOneWidget);
      expect(find.text('Galeria de Documentos'), findsNothing);
      expect(find.text('Fazer backup'), findsNothing);
      final cartao = find.ancestor(of: find.text('Nenhuma arma cadastrada'), matching: find.byType(EmptyCard));
      expect(tester.getSize(cartao).width, 360 - 32);
    });

    testWidgets('ordem: avisos, galeria, documentos, armas, publicidade', (tester) async {
      await _pump(tester, const DashboardScreen(), const Size(412, 2400));
      double y(Finder f) => tester.getTopLeft(f.first).dy;
      final ordem = [
        y(find.textContaining('Vence em 3 dias')),
        y(find.text('Galeria de Documentos')),
        y(find.text('Documentos Pessoais')),
        y(find.text('Minhas Armas')),
        y(find.byType(SponsorBanner, skipOffstage: false)),
      ];
      expect(ordem, [...ordem]..sort());
      expect(find.text('Fazer backup'), findsOneWidget);
    });

    testWidgets('áreas de toque de 48 dp com rótulo', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, const DashboardScreen(), const Size(412, 2400));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
    });
  });

  testWidgets('sair do cadastro com mudanças pede confirmação', (tester) async {
    await _pump(tester, const SizedBox(), const Size(412, 915));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => const AddWeaponScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Taurus');
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sair sem salvar?'), findsOneWidget);
    await tester.tap(find.text('Continuar editando'));
    await tester.pumpAndSettle();
    expect(find.text('Taurus'), findsOneWidget);
  });

  _sizes.forEach((nome, size) {
    group('$nome (${size.width.toInt()}x${size.height.toInt()})', () {
      testWidgets('tela inicial', (tester) async {
        await _pump(tester, const DashboardScreen(), size);
        expect(find.text('Minhas Armas'), findsOneWidget);
        expect(find.text('Documentos Pessoais'), findsOneWidget);
        expect(find.text('Pistola Taurus'), findsOneWidget);
      });

      testWidgets('detalhe da arma', (tester) async {
        await _pump(tester, WeaponDetailScreen(weapon: _weapons.first), size);
        expect(find.text('Documentos'), findsOneWidget);
      });

      testWidgets('nova arma', (tester) async {
        await _pump(tester, const AddWeaponScreen(), size);
        // Botão de salvar fica abaixo da dobra em tela curta, então a
        // verificação é pelo título da tela.
        expect(find.text('Nova Arma'), findsOneWidget);
      });

      testWidgets('novo documento pessoal', (tester) async {
        await _pump(tester, const AddDocumentScreen(), size);
        expect(find.text('Tipo de documento'), findsOneWidget);
        expect(find.text('Certificado de Registro (CR)'), findsOneWidget);
        expect(find.text('Salvar documento'), findsOneWidget);
      });

      testWidgets('novo documento da arma', (tester) async {
        await _pump(
          tester,
          const AddDocumentScreen(weaponId: 1, weaponName: 'Pistola Taurus'),
          size,
        );
        expect(find.text('Registro da Arma (CRAF)'), findsOneWidget);
        expect(find.text('Guia de Tráfego'), findsOneWidget);
        expect(find.text('Outro documento'), findsOneWidget);
      });

      testWidgets('lembrete de frequências', (tester) async {
        await _pump(tester, const HabitualityScreen(), size);
        expect(find.text('Lembrete de Frequências'), findsOneWidget);
        expect(find.textContaining('Clube de Tiro Municipal'), findsOneWidget);
      });

      testWidgets('galeria de documentos', (tester) async {
        await _pump(tester, const DocumentGalleryScreen(), size);
        expect(find.text('1/4'), findsOneWidget);
        expect(find.text(LegalTexts.galleryNote), findsOneWidget);
        expect(find.byTooltip('Fechar'), findsOneWidget);
      });

      testWidgets('política de privacidade', (tester) async {
        await _pump(tester, const PrivacyPolicyScreen(), size);
      });

      testWidgets('menu lateral', (tester) async {
        await _pump(tester, const Scaffold(drawer: AppDrawer(), body: SizedBox()), size);
      });
    });
  });
}
