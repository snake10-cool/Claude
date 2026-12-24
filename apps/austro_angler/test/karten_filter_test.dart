import 'dart:convert';
import 'dart:io';

import 'package:austro_angler/data/fische.dart';
import 'package:austro_angler/models/gewaesser.dart';
import 'package:austro_angler/services/alle_gewaesser.dart';
import 'package:austro_angler/services/karten_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(alleGewaesser.laden);

  final osm = Gewaesser.osm(
    id: 'x1',
    name: 'Testsee',
    typ: GewaesserTyp.see,
    land: alleGewaesser.liste.first.land,
    bezirk: 'Braunau',
    gemeinden: const ['Schalchen'],
    position: alleGewaesser.liste.first.position,
    groesse: 5,
    stand: '2026',
  );
  final geprueft = osm.mitPruefung({
    'lat': 48.1,
    'lon': 13.1,
    'fische': ['zander'],
    'preise': [
      ['Tageskarte', 25],
    ],
    'kauf': 'Verein',
    'quelle': 'test',
    'stand': '2026',
    'url': 'https://example.com',
  });

  test('Prüfung setzt Häkchen, Lage und Infos, der Name bleibt gleich', () {
    expect(osm.geprueft, isFalse);
    expect(geprueft.geprueft, isTrue);
    expect(geprueft.position.latitude, 48.1);
    expect(geprueft.hinweis, isNull);
    expect(geprueft.anzeigeName, osm.anzeigeName);
  });

  test('Filter', () {
    expect(const KartenFilter().passt(osm), isTrue);
    expect(const KartenFilter().anzahl, 0);
    expect(const KartenFilter(nurGeprueft: true).passt(osm), isFalse);
    expect(const KartenFilter(nurGeprueft: true).passt(geprueft), isTrue);
    expect(const KartenFilter(nurFavoriten: true).passt(osm), isFalse);
    expect(const KartenFilter(nurFavoriten: true).passt(osm, favorit: true),
        isTrue);
    expect(const KartenFilter(typen: {GewaesserTyp.bach}).passt(osm), isFalse);
    expect(const KartenFilter(maxPreis: 20).passt(geprueft), isFalse);
    expect(const KartenFilter(maxPreis: 30).passt(geprueft), isTrue);
    // Nur typische Fische sind keine sichere Info.
    expect(osm.fischarten, contains('zander'));
    expect(const KartenFilter(fisch: 'zander').passt(osm), isFalse);
    expect(const KartenFilter(fisch: 'zander').passt(geprueft), isTrue);
  });

  test('geprueft.json ist vollständig und kommt in der Liste an', () {
    final daten = (jsonDecode(File('assets/daten/geprueft.json')
        .readAsStringSync()) as Map)['gewaesser'] as Map;
    final ids = {for (final f in fische) f.id};
    final liste = {
      for (final g in alleGewaesser.liste)
        g.ausOsm ? '${g.id}|${g.bezirk}' : g.id: g,
    };
    for (final id in daten.keys) {
      final g = liste[id];
      if (g == null) continue; // durch handgepflegten Eintrag ersetzt
      // Teil-Infos (`gruen: false`) dürfen nie ein Häkchen bekommen.
      final gruen = (daten[id] as Map)['gruen'] != false;
      expect(g.geprueft, gruen, reason: '$id');
      expect(ids, containsAll(g.fischarten), reason: '$id');
      if (!gruen) continue;
      expect(g.fischarten, isNotEmpty, reason: '$id');
      expect(g.kartenverkauf, isNotEmpty, reason: '$id');
    }
    expect(alleGewaesser.liste.where((g) => g.geprueft).length,
        lessThanOrEqualTo(daten.length));
  });
}
