import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raus_in_oesterreich/filter.dart';
import 'package:raus_in_oesterreich/modelle.dart';
import 'package:raus_in_oesterreich/quellen.dart';

Eintrag termin(String name, List<Termin> t, {String quelle = quelleGrund, String? id}) => Eintrag(
    id: id ?? name, name: name, ort: 'Linz', land: 'O', kat: 'musik', quelle: quelle, termine: t);

String tm(List<Map<String, Object?>> events) => jsonEncode({
      '_embedded': {'events': events},
      'page': {'totalPages': 3},
    });

Map<String, Object?> show(String tag, {String? status}) => {
      'name': 'Testkonzert',
      'url': 'https://www.ticketmaster.at/x',
      'dates': {
        'start': {'localDate': tag, 'localTime': '20:00:00'},
        'status': {'code': status ?? 'onsale'},
      },
      'classifications': [
        {'segment': {'name': 'Music'}},
      ],
      '_embedded': {
        'venues': [
          {'name': 'Stadthalle', 'city': {'name': 'Braunau'}, 'postalCode': '5280'},
        ],
      },
    };

void main() {
  final heute = DateTime(2026, 12, 25);

  test('Grundliste ist vollständig und gültig', () {
    final g = grundLesen(File('assets/daten/grund.json').readAsStringSync());
    expect(g.where((e) => !e.istAusflug), hasLength(23));
    expect(g.where((e) => e.istAusflug), hasLength(45));
    expect(g.map((e) => e.id).toSet(), hasLength(68));
    for (final e in g) {
      expect(laender, contains(e.land));
      expect(kategorien, contains(e.kat));
    }
  });

  test('Linztermine: Umlaute, Termine und Links stimmen', () {
    final l = linzLesen(File('test/daten/linz.xml').readAsBytesSync());
    final markt = l.firstWhere((e) => e.id == 'l:701018');
    expect(markt.name, 'Stadtmarkt Hauptplatz | LINZER GENUSS MÄRKTE');
    expect(markt.kat, 'messe');
    expect(markt.merkmale, 'k');
    expect(markt.termine.first.von, DateTime(2026, 12, 25, 8));
    expect(markt.ort, 'Hauptplatz, Linz');
    expect(markt.link, 'https://www.linztermine.at/event/701018');
    expect(markt.text, contains('Gemüse'));
    expect(markt.text, isNot(contains('&')));
  });

  test('Ticketmaster: fasst Termine zusammen und lässt Abgesagtes weg', () {
    final (l, seiten) = ticketmasterLesen(
        tm([show('2027-02-01'), show('2027-02-02'), show('2027-02-03', status: 'cancelled')]));
    expect(seiten, 3);
    expect(l, hasLength(1));
    expect(l.single.termine, hasLength(2));
    expect(l.single.land, 'O');
    expect(l.single.kat, 'musik');
    expect(ticketmasterLesen('{"page":{"totalPages":0}}').$1, isEmpty);
  });

  test('Bundesland aus Name, Stadt und Postleitzahl', () {
    expect(landAus('Tyrol', null, ''), 'T');
    expect(landAus(null, '1150', 'Vienna'), 'W');
    expect(landAus(null, '5020', 'x'), 'S');
    expect(landAus(null, '5201', 'x'), 'S');
    expect(landAus(null, '9900', 'Lienz'), 'T');
    expect(landAus(null, null, 'x'), '');
  });

  test('Filter prüft einzelne Termine, nicht nur Anfang und Ende', () {
    final e = termin('Markt', [
      Termin(DateTime(2026, 12, 29), DateTime(2026, 12, 29)),
      Termin(DateTime(2027, 1, 5), DateTime(2027, 1, 5)),
    ]);
    Filter am(int m, int t, [int j = 2027]) => Filter(von: DateTime(j, m, t), bis: DateTime(j, m, t));
    expect(am(1, 5).passt(e, heute), isTrue);
    expect(am(1, 2).passt(e, heute), isFalse);
    expect(const Filter().passt(e, DateTime(2027, 1, 6)), isFalse);
  });

  test('Ausflüge richten sich nach der Saison', () {
    const e = Eintrag(id: 'x', name: 'Höhle', ort: 'Werfen', land: 'S', kat: 'natur',
        quelle: quelleGrund, monatVon: 5, monatBis: 10);
    expect(const Filter().passt(e, heute), isTrue);
    expect(Filter(von: heute, bis: heute).passt(e, heute), isFalse);
    expect(Filter(von: DateTime(2027, 4, 30), bis: DateTime(2027, 5, 1)).passt(e, heute), isTrue);
  });

  test('Vorbeies wird erkannt', () {
    final t = Termin(DateTime(2026, 12, 25, 8), DateTime(2026, 12, 25, 12), zeit: true);
    expect(t.vorbei(DateTime(2026, 12, 25, 11)), isFalse);
    expect(t.vorbei(DateTime(2026, 12, 25, 13)), isTrue);
    final tag = Termin(DateTime(2026, 12, 25), DateTime(2026, 12, 25));
    expect(tag.vorbei(DateTime(2026, 12, 25, 23)), isFalse);
  });

  test('Mischen vereint Blöcke und bevorzugt Live-Daten', () {
    Termin t(int d) => Termin(DateTime(2027, 1, d), DateTime(2027, 1, d));
    final m = mischen([
      termin('Fest', [t(1)]),
      termin('FEST', [t(1)], quelle: quelleLinz, id: 'l:1'),
      termin('FEST', [t(1), t(9)], quelle: quelleLinz, id: 'l:1'),
    ]);
    expect(m, hasLength(1));
    expect(m.single.termine, hasLength(2));
  });

  test('Nur Web-Links werden übernommen', () {
    expect(webLink('javascript:alert(1)'), isNull);
    expect(webLink('https://a.at/x'), 'https://a.at/x');
  });
}
