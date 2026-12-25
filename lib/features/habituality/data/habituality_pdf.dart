import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../shared/models/habituality_entry.dart';

/// Gera o relatório anual do lembrete de frequências em PDF — um controle
/// pessoal do atirador, não o comprovante de habitualidade (esse é emitido
/// pela entidade de tiro).
class HabitualityPdf {
  static const _navy = PdfColor.fromInt(0xFF1A2744);
  static const _gold = PdfColor.fromInt(0xFFD4A843);

  static Future<File> generate({
    required int year,
    required List<HabitualityEntry> entries,
  }) async {
    final fmt = DateFormat('dd/MM/yyyy');
    final timeFmt = DateFormat('HH:mm');
    final doc = pw.Document();

    final sorted = [...entries]..sort((a, b) => a.date.compareTo(b.date));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'Gerado pelo app Carteira do CAC em ${fmt.format(DateTime.now())} - página ${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (ctx) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _navy,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Lembrete de Frequências',
                      style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Controle pessoal de idas ao clube - Ano $year',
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
              _stat(sorted.length == 1 ? 'Registro' : 'Registros', '${sorted.length}'),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: ['Data', 'Hora', 'Clube', 'Arma'],
            data: [
              for (final e in sorted)
                [
                  fmt.format(e.date),
                  timeFmt.format(e.date),
                  pdfSafeText(e.club),
                  pdfSafeText(e.caliber ?? '-'),
                ],
            ],
            headerStyle: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: _navy),
            cellStyle: const pw.TextStyle(fontSize: 9),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF1F4FA)),
            columnWidths: {
              0: const pw.FlexColumnWidth(1.4),
              1: const pw.FlexColumnWidth(1),
              2: const pw.FlexColumnWidth(3),
              3: const pw.FlexColumnWidth(2),
            },
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Este relatório é um controle pessoal e não comprova habitualidade. '
            'O comprovante é emitido pelo clube ou entidade de tiro.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'frequencias_$year.pdf'));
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
            pw.Text(value, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _navy)),
            pw.SizedBox(height: 2),
            pw.Text(label, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          ],
        ),
      ),
    );
  }
}

/// A fonte padrão do PDF só tem caracteres latinos: aspas curvas, travessões
/// e emojis colados do teclado do celular sairiam como um quadrado.
String pdfSafeText(String text) {
  const replacements = {'\u2013': '-', '\u2014': '-', '\u2018': "'", '\u2019': "'", '\u201C': '"', '\u201D': '"'};
  final result = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (rune <= 0xFF) {
      result.write(char);
    } else {
      result.write(replacements[char] ?? '');
    }
  }
  return result.toString().trim();
}
