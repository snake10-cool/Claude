import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../data/fische.dart';
import '../models/fang.dart';

/// Jahres-Fangmeldung für den Verein (ab 1.3): pro Revier und Fischart
/// entnommene Stück, Gewicht und Zurückgesetzte – als PDF und CSV.

/// Eine Zeile der Meldung.
typedef FanglistenZeile = ({
  String revier,
  String art,
  int entnommen,
  int gramm,
  int zurueck,
});

const ohneRevier = '(ohne Gewässer)';

/// Fänge eines Jahres, optional nur in [reviere] (leer = alle).
List<Fang> fanglisteFaenge(List<Fang> alle, int jahr, Set<String> reviere) => [
      for (final f in alle)
        if (f.datum.year == jahr &&
            (reviere.isEmpty || reviere.contains(_revier(f))))
          f,
    ]..sort((a, b) => a.datum.compareTo(b.datum));

String _revier(Fang f) =>
    f.gewaesser.trim().isEmpty ? ohneRevier : f.gewaesser.trim();

String _art(String id) => (fischById(id)?.name ?? id).split(' (').first;

/// Zusammenfassung pro Revier und Art, sortiert nach Revier und Art.
List<FanglistenZeile> fanglisteZeilen(List<Fang> faenge) {
  final m = <(String, String), FanglistenZeile>{};
  for (final f in faenge) {
    final k = (_revier(f), _art(f.fischId));
    final alt = m[k] ??
        (revier: k.$1, art: k.$2, entnommen: 0, gramm: 0, zurueck: 0);
    m[k] = f.zurueckgesetzt
        ? (
            revier: alt.revier,
            art: alt.art,
            entnommen: alt.entnommen,
            gramm: alt.gramm,
            zurueck: alt.zurueck + 1,
          )
        : (
            revier: alt.revier,
            art: alt.art,
            entnommen: alt.entnommen + 1,
            gramm: alt.gramm + (f.gewichtG ?? 0),
            zurueck: alt.zurueck,
          );
  }
  return m.values.toList()
    ..sort((a, b) => a.revier == b.revier
        ? a.art.compareTo(b.art)
        : a.revier.compareTo(b.revier));
}

String _kg(int gramm) =>
    (gramm / 1000).toStringAsFixed(1).replaceAll('.', ',');

String _zwei(int z) => z.toString().padLeft(2, '0');

String _datum(DateTime d) => '${_zwei(d.day)}.${_zwei(d.month)}.${d.year}';

String _csvFeld(Object? w) {
  final t = (w ?? '').toString();
  return RegExp(r'[;"\n\r]').hasMatch(t) ? '"${t.replaceAll('"', '""')}"' : t;
}

/// CSV (Semikolon, BOM – öffnet in Excel direkt): erst die Summen pro Revier
/// und Art, darunter die entnommenen Fische einzeln.
String vereinsFanglisteCsv(
    List<Fang> faenge, int jahr, String verein, String name) {
  final zeilen = <List<Object>>[
    ['Fangmeldung', jahr, 'Verein', verein, 'Name', name],
    [],
    ['Revier', 'Fischart', 'Entnommen (Stk.)', 'Gewicht (kg)',
      'Zurückgesetzt'],
    for (final z in fanglisteZeilen(faenge))
      [z.revier, z.art, z.entnommen, _kg(z.gramm), z.zurueck],
    [],
    ['Datum', 'Revier', 'Fischart', 'Länge (cm)', 'Gewicht (g)'],
    for (final f in faenge)
      if (!f.zurueckgesetzt)
        [
          _datum(f.datum),
          _revier(f),
          _art(f.fischId),
          f.laengeCm?.toStringAsFixed(0) ?? '',
          f.gewichtG ?? '',
        ],
  ];
  return '﻿${zeilen.map((z) => z.map(_csvFeld).join(';')).join('\r\n')}\r\n';
}

String _dateiName(String verein, int jahr) {
  final v = verein.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_');
  return 'Fangmeldung_${v.isEmpty ? '' : '${v}_'}$jahr';
}

Future<void> vereinsFanglisteCsvTeilen(
    List<Fang> faenge, int jahr, String verein, String name) async {
  final ordner = await getTemporaryDirectory();
  final datei = File('${ordner.path}/${_dateiName(verein, jahr)}.csv');
  await datei.writeAsString(vereinsFanglisteCsv(faenge, jahr, verein, name),
      encoding: utf8);
  await SharePlus.instance.share(ShareParams(
    files: [XFile(datei.path, mimeType: 'text/csv')],
    text: 'Fangmeldung $jahr${verein.isEmpty ? '' : ' – $verein'}',
  ));
}

Future<void> vereinsFanglistePdf(List<Fang> faenge, int jahr, String verein,
    String name, Set<String> reviere) async {
  final zeilen = fanglisteZeilen(faenge);
  final entnommen = faenge.where((f) => !f.zurueckgesetzt).toList();
  final doc = pw.Document(title: 'Fangmeldung $jahr', author: name);
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (_) => [
        pw.Text('Jahres-Fangmeldung $jahr',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 8),
        pw.Text('Verein: ${verein.isEmpty ? '______________________________' : verein}'),
        pw.SizedBox(height: 4),
        pw.Text('Name: $name ______________________________'),
        pw.SizedBox(height: 4),
        pw.Text('Mitglieds-/Lizenz-Nr.: ________________'),
        pw.SizedBox(height: 4),
        pw.Text('Reviere: ${reviere.isEmpty ? 'alle' : (reviere.toList()..sort()).join(', ')}'),
        pw.SizedBox(height: 12),
        pw.Text('Fänge gesamt: ${faenge.length}   ·   entnommen: '
            '${entnommen.length}   ·   zurückgesetzt: '
            '${faenge.length - entnommen.length}'),
        pw.SizedBox(height: 12),
        if (zeilen.isEmpty)
          pw.Text('Keine Fänge in $jahr.')
        else
          pw.TableHelper.fromTextArray(
            headers: ['Revier', 'Fischart', 'Entnommen (Stk.)',
              'Gewicht (kg)', 'Zurückgesetzt'],
            data: [
              for (final z in zeilen)
                [z.revier, z.art, '${z.entnommen}', _kg(z.gramm),
                  '${z.zurueck}'],
            ],
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
        pw.SizedBox(height: 16),
        pw.Text('Entnommene Fische im Einzelnen:',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        if (entnommen.isEmpty)
          pw.Text('Keine.')
        else
          pw.TableHelper.fromTextArray(
            headers: ['Datum', 'Revier', 'Fischart', 'Länge', 'Gewicht'],
            data: [
              for (final f in entnommen)
                [
                  _datum(f.datum),
                  _revier(f),
                  _art(f.fischId),
                  f.laengeCm == null ? '' : '${f.laengeCm!.toStringAsFixed(0)} cm',
                  f.gewichtG == null ? '' : '${f.gewichtG} g',
                ],
            ],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
        pw.SizedBox(height: 32),
        pw.Text('Datum, Unterschrift: _______________________________'),
        pw.SizedBox(height: 8),
        pw.Text('Erstellt mit Austro Angler aus dem persönlichen Fangbuch.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
      ],
    ),
  );
  await Printing.sharePdf(
      bytes: await doc.save(), filename: '${_dateiName(verein, jahr)}.pdf');
}
