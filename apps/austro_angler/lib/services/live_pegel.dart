import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Live-Pegel und Wassertemperatur aus amtlichen offenen Daten (CC BY 4.0),
/// ab 1.7. Rohdaten, nicht amtlich geprüft.
enum PegelArt {
  wasserstand('Wasserstand', 'cm'),
  abfluss('Abfluss', 'm³/s'),
  temperatur('Wassertemperatur', '°C');

  const PegelArt(this.titel, this.einheit);
  final String titel, einheit;
}

class PegelMessung {
  const PegelMessung(this.station, this.gewaesser, this.ort, this.art, this.wert,
      this.zeit, this.quelle);

  final String station, gewaesser, quelle;
  final LatLng ort;
  final PegelArt art;
  final double wert;
  final DateTime zeit;
}

const _quelleBund = 'BMLUK / Hydrographische Dienste Österreichs';
const _quelleTirol = 'Land Tirol – data.tirol.gv.at';
const _quelleSalzburg = 'Land Salzburg – data.salzburg.gv.at';

/// Gauß-Krüger (BMN) → Länge/Breite. Ohne Datumsumrechnung (~100 m genau),
/// das reicht zum Finden der nächsten Messstelle.
LatLng gaussKrueger(double rechts, double hoch, int epsg) {
  final (mitte, ost) = switch (epsg) {
    31257 => (10 + 1 / 3, 150000.0),
    31258 => (13 + 1 / 3, 450000.0),
    _ => (16 + 1 / 3, 750000.0),
  };
  const a = 6377397.155, f = 1 / 299.1528128;
  const e2 = f * (2 - f), es2 = e2 / (1 - e2);
  final x = rechts - ost, y = hoch + 5000000;
  final mu = y / (a * (1 - e2 / 4 - 3 * e2 * e2 / 64));
  final e1 = (1 - sqrt(1 - e2)) / (1 + sqrt(1 - e2));
  final phi = mu +
      (3 * e1 / 2 - 27 * pow(e1, 3) / 32) * sin(2 * mu) +
      (21 * e1 * e1 / 16) * sin(4 * mu) +
      (151 * pow(e1, 3) / 96) * sin(6 * mu);
  final s = sin(phi), c = cos(phi), t = tan(phi);
  final n = a / sqrt(1 - e2 * s * s);
  final r = a * (1 - e2) / pow(1 - e2 * s * s, 1.5);
  final cc = es2 * c * c, d = x / n;
  final lat = phi -
      (n * t / r) *
          (d * d / 2 - (5 + 3 * t * t + 10 * cc) * pow(d, 4) / 24);
  final lon = (d - (1 + 2 * t * t + cc) * pow(d, 3) / 6) / c;
  return LatLng(lat * 180 / pi, mitte + lon * 180 / pi);
}

/// Gesamtösterreich (GeoJSON): Abfluss oder Wasserstand, keine Temperatur.
List<PegelMessung> messungenBund(String json) {
  final aus = <PegelMessung>[];
  for (final f in (jsonDecode(json)['features'] as List)) {
    final p = f['properties'] as Map, k = f['geometry']?['coordinates'];
    final wert = p['wert'], zeit = DateTime.tryParse('${p['zeitpunkt']}');
    final art = switch (p['parameter']) {
      'Q' => PegelArt.abfluss,
      'W' when p['einheit'] == 'cm' => PegelArt.wasserstand,
      _ => null,
    };
    if (wert is! num || zeit == null || art == null || k is! List) continue;
    aus.add(PegelMessung(
        '${p['messstelle']}',
        '${p['gewaesser']}',
        LatLng((k[1] as num).toDouble(), (k[0] as num).toDouble()),
        art,
        wert.toDouble(),
        zeit,
        _quelleBund));
  }
  return aus;
}

/// CSV von Tirol und Salzburg: je Messstelle und Größe der neueste Wert.
List<PegelMessung> messungenCsv(String csv, String quelle) {
  final zeilen = const LineSplitter().convert(csv);
  if (zeilen.length < 2) return const [];
  final kopf = zeilen.first.split(';');
  int spalte(String name) => kopf.indexWhere((k) => k.startsWith(name));
  final iStation = spalte('Stationsname'),
      iWasser = spalte('Gew'),
      iArt = spalte('Parameter'),
      iZeit = spalte('Zeitstempel'),
      iWert = spalte('Wert'),
      iEinheit = spalte('Einheit'),
      iRechts = spalte('Rechtswert'),
      iHoch = spalte('Hochwert'),
      iEpsg = spalte('EPSG');
  final spalten = [
    iStation, iWasser, iArt, iZeit, iWert, iEinheit, iRechts, iHoch, iEpsg //
  ];
  if (spalten.any((i) => i < 0)) return const [];

  double? zahl(String s) =>
      double.tryParse(s.replaceAll(RegExp(r'[^0-9.,-]'), '').replaceAll(',', '.'));

  final neu = <String, PegelMessung>{};
  for (final zeile in zeilen.skip(1)) {
    final z = zeile.split(';');
    if (z.length < kopf.length) continue;
    final art = switch ((z[iArt], z[iEinheit])) {
      ('W', 'cm') => PegelArt.wasserstand,
      ('WT', _) => PegelArt.temperatur,
      ('Q', _) => PegelArt.abfluss,
      _ => null,
    };
    final wert = zahl(z[iWert]);
    final zeit = DateTime.tryParse(
        z[iZeit].split(' ').first.replaceAll('.', '-'));
    final rechts = zahl(z[iRechts]), hoch = zahl(z[iHoch]);
    final epsg = int.tryParse(z[iEpsg].split(':').last);
    if (art == null ||
        wert == null ||
        zeit == null ||
        rechts == null ||
        hoch == null ||
        epsg == null) {
      continue;
    }
    final schluessel = '${z[iStation]}|${art.name}';
    if (neu[schluessel]?.zeit.isAfter(zeit) ?? false) continue;
    neu[schluessel] = PegelMessung(z[iStation], z[iWasser],
        gaussKrueger(rechts, hoch, epsg), art, wert, zeit, quelle);
  }
  return neu.values.toList();
}

String _name(String s) => s.toLowerCase().split(' (').first.trim();

/// Je Größe die nächste Messstelle am selben Gewässer (höchstens [maxKm]).
/// Werte älter als ein Tag zählen nicht.
List<PegelMessung> passendeMessungen(
    Iterable<PegelMessung> alle, String gewaesserName, LatLng ort,
    {double maxKm = 40, DateTime? jetzt}) {
  final namen = {for (final n in gewaesserName.split('/')) _name(n)};
  final ab = (jetzt ?? DateTime.now()).subtract(const Duration(days: 1));
  const abstand = Distance();
  double km(PegelMessung m) => abstand.as(LengthUnit.Meter, ort, m.ort) / 1000;
  return [
    for (final art in PegelArt.values)
      ?(alle
              .where((m) =>
                  m.art == art &&
                  m.zeit.isAfter(ab) &&
                  namen.contains(_name(m.gewaesser)) &&
                  km(m) <= maxKm)
              .toList()
            ..sort((x, y) => km(x).compareTo(km(y))))
          .firstOrNull,
  ];
}

/// Kurze Einschätzung, wie sich die Wassertemperatur auf das Beißen auswirkt.
String beissText(double grad) => switch (grad) {
      < 4 => 'Sehr kalt: Fische fressen wenig. Langsam und klein anbieten.',
      < 10 => 'Kalt: gut für Forelle und Huchen, Friedfische träge.',
      < 18 => 'Günstig für Forelle, Hecht und Zander.',
      < 24 => 'Warm: gut für Karpfen, Schleie und Wels.',
      _ => 'Sehr warm: am besten früh oder spät fischen.',
    };

class LivePegel {
  LivePegel({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  Future<List<PegelMessung>>? _cache;
  DateTime? _stand;

  static const _bund = 'https://gis.lfrz.gv.at/api/geodata/i000501/ogc/features'
      '/v1/collections/i000501:pegel_aktuell/items'
      '?f=application%2Fgeo%2Bjson&limit=5000';
  static const _tirol = 'https://hydro.tirol.gv.at/ogd';
  static const _salzburg = 'https://www.salzburg.gv.at/ogd/'
      '56c28e2d-8b9e-41ba-b7d6-fa4896b5b48b/Hydrografie%20Seen.txt';

  Future<List<PegelMessung>> _eine(
      String url, List<PegelMessung> Function(String) lesen, Encoding code) async {
    try {
      final a = await _client
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      return a.statusCode == 200 ? lesen(code.decode(a.bodyBytes)) : const [];
    } catch (_) {
      return const []; // Eine Quelle weg: die anderen zählen trotzdem.
    }
  }

  /// Alle Messungen, 15 Minuten zwischengespeichert.
  Future<List<PegelMessung>> laden() {
    final jetzt = DateTime.now();
    if (_cache == null ||
        jetzt.difference(_stand!) > const Duration(minutes: 15)) {
      _stand = jetzt;
      _cache = Future.wait([
        _eine(_bund, messungenBund, utf8),
        for (final f in const ['OGD_W.csv', 'OGD_WT.csv'])
          _eine('$_tirol/$f', (s) => messungenCsv(s, _quelleTirol), latin1),
        _eine(_salzburg, (s) => messungenCsv(s, _quelleSalzburg), latin1),
      ]).then((l) => [for (final x in l) ...x]);
    }
    return _cache!;
  }
}

final livePegel = LivePegel();
