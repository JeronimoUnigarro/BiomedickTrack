import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'format.dart';

typedef ReportRow = Map<String, String>;

/// Equivale a la exportación PDF de Equipos.tsx / Reportes.tsx: tabla con
/// título y fecha. Abre el diálogo del sistema para guardar, imprimir o
/// compartir.
Future<void> exportPdf({
  required String title,
  required List<ReportRow> rows,
  required String filename,
}) async {
  final headers = rows.isNotEmpty ? rows.first.keys.toList() : ['Mensaje'];
  final data = rows.isNotEmpty
      ? rows.map((r) => headers.map((h) => r[h] ?? '').toList()).toList()
      : [
          ['Sin datos para el rango seleccionado']
        ];
  final doc = pw.Document();
  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.a4.landscape,
    margin: const pw.EdgeInsets.all(28),
    build: (_) => [
      pw.Text(title,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 4),
      pw.Text('Generado desde BiomedicTrack - ${fDate(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      pw.SizedBox(height: 14),
      pw.TableHelper.fromTextArray(
        headers: headers,
        data: data,
        headerStyle:
            pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        cellStyle: const pw.TextStyle(fontSize: 8),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
        border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
        cellAlignment: pw.Alignment.topLeft,
      ),
    ],
  ));
  await Printing.sharePdf(bytes: await doc.save(), filename: '$filename.pdf');
}

String _esc(String v) => v
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#039;');

/// Igual que la web: tabla HTML guardada como .xls (Excel la abre).
Future<void> exportExcel({
  required String title,
  required List<ReportRow> rows,
  required String filename,
}) async {
  final headers = rows.isNotEmpty ? rows.first.keys.toList() : ['Mensaje'];
  final data = rows.isNotEmpty
      ? rows
      : [
          {'Mensaje': 'Sin datos para el rango seleccionado'}
        ];
  final html = StringBuffer()
    ..write('<!doctype html><html><head><meta charset="utf-8" />'
        '<title>${_esc(title)}</title></head><body>')
    ..write('<h1>${_esc(title)}</h1><p>Generado desde BiomedicTrack</p>')
    ..write('<table border="1"><thead><tr>')
    ..write(headers.map((h) => '<th>${_esc(h)}</th>').join())
    ..write('</tr></thead><tbody>');
  for (final r in data) {
    html.write('<tr>${headers.map((h) => '<td>${_esc(r[h] ?? '')}</td>').join()}</tr>');
  }
  html.write('</tbody></table></body></html>');

  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$filename.xls');
  await file.writeAsBytes(utf8.encode(html.toString()));
  await SharePlus.instance.share(ShareParams(
    files: [XFile(file.path, mimeType: 'application/vnd.ms-excel')],
    subject: title,
  ));
}
