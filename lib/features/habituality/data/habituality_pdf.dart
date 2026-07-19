import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../shared/models/habituality_entry.dart';

/// Gera o relatório anual de habitualidade em PDF, pronto para anexar ao
/// processo de renovação ou entregar ao despachante.
class HabitualityPdf {
  static const _green = PdfColor.fromInt(0xFF1F3023);
  static const _gold = PdfColor.fromInt(0xFFC9A85C);

  static Future<File> generate({
    required int year,
    required List<HabitualityEntry> entries,
  }) async {
    final fmt = DateFormat('dd/MM/yyyy');
    final doc = pw.Document();

    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));
    final totalShots = sorted.fold<int>(0, (sum, e) => sum + e.shots);
    final trainings = sorted.where((e) => e.activityType == ActivityType.treino).length;
    final competitions = sorted.where((e) => e.activityType == ActivityType.competicao).length;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'Gerado pelo app Carteira do CAC em ${fmt.format(DateTime.now())} — página ${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (ctx) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _green,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Relatório de Habitualidade',
                      style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Registro de treinos e competições — Ano $year',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 10),
                    ),
                  ],
                ),
                pw.Text(
                  'Carteira do CAC',
                  style: pw.TextStyle(color: _gold, fontSize: 12, fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              _stat('Registros', '${sorted.length}'),
              pw.SizedBox(width: 10),
              _stat('Treinos', '$trainings'),
              pw.SizedBox(width: 10),
              _stat('Competições', '$competitions'),
              pw.SizedBox(width: 10),
              _stat('Disparos', '$totalShots'),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Data', 'Atividade', 'Clube / Local', 'Calibre', 'Disparos'],
            data: [
              for (final e in sorted)
                [
                  fmt.format(e.date),
                  e.activityType.label,
                  e.club,
                  e.caliber ?? '-',
                  '${e.shots}',
                ],
            ],
            headerStyle: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: _green),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF2F4F0)),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.4),
              1: const pw.FlexColumnWidth(1.4),
              2: const pw.FlexColumnWidth(3),
              3: const pw.FlexColumnWidth(1.2),
              4: const pw.FlexColumnWidth(1),
            },
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Este relatório é um controle pessoal do atirador. Os registros oficiais de '
            'habitualidade são os livros/atas do clube de tiro onde as atividades foram realizadas.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'habitualidade_$year.pdf'));
    await file.writeAsBytes(await doc.save());
    return file;
  }

  static pw.Widget _stat(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            pw.Text(value, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _green)),
            pw.SizedBox(height: 2),
            pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
          ],
        ),
      ),
    );
  }
}
