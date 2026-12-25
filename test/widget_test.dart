import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:carteira_cac/core/theme/app_colors.dart';
import 'package:carteira_cac/core/theme/app_theme.dart';
import 'package:carteira_cac/features/gallery/presentation/document_gallery_screen.dart';
import 'package:carteira_cac/features/dashboard/presentation/widgets/expiry_alerts.dart';
import 'package:carteira_cac/features/dashboard/presentation/widgets/weapon_grid.dart';
import 'package:carteira_cac/features/habituality/data/habituality_pdf.dart';
import 'package:carteira_cac/shared/models/document_model.dart';
import 'package:carteira_cac/shared/widgets/attachment_draft.dart';
import 'package:carteira_cac/shared/widgets/attachment_view.dart';
import 'package:carteira_cac/shared/widgets/document_labels.dart';
import 'package:carteira_cac/shared/widgets/document_viewer_screen.dart';
import 'package:carteira_cac/shared/widgets/feedback.dart';

DocumentModel _doc({int id = 1, int? weaponId, String type = 'CR', String title = 'CR', DateTime? expiry}) =>
    DocumentModel(
      id: id,
      weaponId: weaponId,
      type: type,
      title: title,
      expiryDate: expiry,
      createdAt: DateTime(2026),
    );

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('texto de vencimento', () {
    final now = DateTime(2026, 12, 25, 22, 30);
    String phrase(int d) => expiryPhrase(DateTime(2026, 12, 25 + d), now: now);

    test('conta dias de calendário, a qualquer hora do dia', () {
      expect(phrase(-5), 'Vencido há 5 dias');
      expect(phrase(-1), 'Vencido há 1 dia');
      expect(phrase(0), 'Vence hoje');
      expect(phrase(1), 'Vence amanhã');
      expect(phrase(12), 'Vence em 12 dias');
    });

    test('inclui a data', () {
      expect(expiryPhraseWithDate(DateTime(2026, 12, 20), now: now), 'Vencido há 5 dias (20/12/2026)');
    });
  });

  test('título antigo vira nome por extenso; nome digitado é mantido', () {
    expect(documentTitle(_doc(type: 'GUIA_TRAFEGO', title: 'Guias')), 'Guia de Tráfego');
    expect(documentTitle(_doc(type: 'GUIA_TRAFEGO', title: 'Guia SP')), 'Guia SP');
    expect(documentTitle(_doc(type: 'OUTRO', title: 'Guias')), 'Guias');
  });

  group('anexo em edição', () {
    late List<String?> deleted;
    AttachmentDraft draft(String? original) => AttachmentDraft(original, delete: (p) async => deleted.add(p));
    setUp(() => deleted = []);

    test('trocar e desistir mantém o arquivo anterior', () async {
      final d = draft('antiga.jpg');
      await d.replace('nova1.jpg');
      await d.replace('nova2.jpg');
      expect(deleted, ['nova1.jpg']);
      await d.discard();
      expect(deleted, ['nova1.jpg', 'nova2.jpg']);
    });

    test('salvar mantém o novo e deixa o antigo para o provider', () async {
      final d = draft('antiga.jpg');
      await d.replace('nova.jpg');
      await d.commit();
      await d.discard();
      expect(d.current, 'nova.jpg');
      expect(deleted, isEmpty);
    });

    test('remover não apaga o arquivo salvo', () async {
      final d = draft('antiga.jpg');
      await d.remove();
      expect(d.changed, isTrue);
      expect(d.current, isNull);
      expect(deleted, isEmpty);
    });

    test('permissão negada orienta em vez de mostrar erro técnico', () {
      expect(attachmentErrorMessage('camera_access_denied'), contains('câmera'));
      expect(attachmentErrorMessage('photo_access_denied'), contains('fotos'));
      expect(attachmentErrorMessage('qualquer'), isNot(contains('qualquer')));
    });
  });

  test('galeria: CR, outros pessoais, depois por arma', () {
    final sorted = sortForGallery([
      _doc(id: 1, weaponId: 2, type: 'CRAF'),
      _doc(id: 2, weaponId: 1, type: 'GUIA_TRAFEGO'),
      _doc(id: 3, type: 'CERT_CLUBE'),
      _doc(id: 4, weaponId: 1, type: 'CRAF'),
      _doc(id: 5),
    ]);
    expect(sorted.map((d) => d.id), [5, 3, 4, 2, 1]);
  });

  test('situação da arma: a pior manda; sem data não é "Em dia"', () {
    final now = DateTime.now();
    expect(worstStatus([]), ExpiryStatus.noExpiry);
    expect(worstStatus([_doc()]), ExpiryStatus.noExpiry);
    expect(
      worstStatus([
        _doc(expiry: now.add(const Duration(days: 300))),
        _doc(expiry: now.subtract(const Duration(days: 9))),
      ]),
      ExpiryStatus.expired,
    );
  });

  test('avisos: vencidos e até 30 dias, do mais atrasado ao mais distante', () {
    final hoje = DateTime.now();
    DateTime em(int d) => DateTime(hoje.year, hoje.month, hoje.day + d);
    final avisos = alertsFrom([
      _doc(id: 1, expiry: em(30)),
      _doc(id: 2, expiry: em(31)),
      _doc(id: 3, expiry: em(-5)),
      _doc(id: 4),
    ]);
    expect(avisos.map((d) => d.id), [3, 1]);
  });

  test('PDF troca caracteres que a fonte padrão não tem', () {
    expect(pdfSafeText('Clube “São João” — tiro 🎯'), 'Clube "São João" - tiro');
  });

  test('cores de texto passam de 4,5:1 em todos os fundos (WCAG AA)', () {
    const backgrounds = [
      AppColors.background,
      AppColors.surface,
      AppColors.surfaceVariant,
      AppColors.surfaceCard,
      AppColors.primary,
      AppColors.primaryLight,
    ];
    final texts = [
      AppColors.textPrimary,
      AppColors.textSecondary,
      AppColors.textDisabled,
      AppColors.accent,
      for (final s in ExpiryStatus.values) s.color,
    ];
    for (final bg in backgrounds) {
      for (final text in texts) {
        expect(_contrast(text, bg), greaterThanOrEqualTo(4.5), reason: '$text sobre $bg');
      }
    }
    expect(_contrast(Colors.white, AppColors.statusExpiredFill), greaterThanOrEqualTo(4.5));
    expect(_contrast(AppColors.textOnAccent, AppColors.accent), greaterThanOrEqualTo(4.5));
    expect(_contrast(AppColors.textOnAccent, AppColors.statusUrgent), greaterThanOrEqualTo(4.5));
  });

  testWidgets('arquivo que sumiu mostra aviso, não tela preta', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: const DocumentViewerScreen(title: 'CR', filePath: 'nao_existe.pdf'),
    ));
    expect(find.text(AttachmentView.missingMessage), findsOneWidget);
    expect(find.byTooltip('Compartilhar documento'), findsOneWidget);
  });

  testWidgets('confirmação: fechar tocando fora vale como não', (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              result = await confirmDialog(context, title: 'T', message: 'M', confirmLabel: 'Sim'),
          child: const Text('abrir'),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
