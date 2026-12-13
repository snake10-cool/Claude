import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fern_konfig.dart';
import 'wecker.dart';
import '../i18n/sprache.dart';

/// Pegel- und Temperatur-Alarm (ab 1.5, Schalter `pegel`).
///
/// Baustein: Die amtlichen Pegeldaten (z. B. hydro OÖ, Salzburg) sind noch
/// nicht freigeschaltet. Die Quelle ist austauschbar und kommt aus der
/// Fern-Konfig (`pegelQuelle`, URL-Vorlage mit `{id}`, `{lat}`, `{lon}`).
/// Erwartete Antwort (JSON):
/// ```
/// { "wasserstand": 182, "temperatur": 11.4, "zeit": "2027-05-19T08:00:00Z" }
/// ```
/// Ohne Quelle zeigt die App „bald verfügbar“.
enum Messgroesse {
  wasserstand('Wasserstand', 'cm'),
  temperatur('Wassertemperatur', '°C');

  const Messgroesse(this.titel, this.einheit);

  final String titel;
  final String einheit;
}

/// Ein Messwert an einem Gewässer.
class PegelWert {
  const PegelWert({this.wasserstand, this.temperatur, this.zeit});

  /// Wasserstand in cm.
  final double? wasserstand;

  /// Wassertemperatur in °C.
  final double? temperatur;
  final DateTime? zeit;

  double? wert(Messgroesse m) => switch (m) {
        Messgroesse.wasserstand => wasserstand,
        Messgroesse.temperatur => temperatur,
      };

  /// Liest die Antwort der Quelle; Unbrauchbares wird `null`.
  static PegelWert? ausJson(Object? j) {
    if (j is! Map) return null;
    double? zahl(Object? v) => v is num && v.isFinite ? v.toDouble() : null;
    final w = PegelWert(
      wasserstand: zahl(j['wasserstand']),
      temperatur: zahl(j['temperatur']),
      zeit: j['zeit'] is String ? DateTime.tryParse(j['zeit'] as String) : null,
    );
    return w.wasserstand == null && w.temperatur == null ? null : w;
  }
}

/// Ein abonnierter Alarm: „melde, wenn [messgroesse] über/unter [schwelle]“.
class PegelAbo {
  const PegelAbo({
    required this.gewaesserId,
    required this.gewaesserName,
    required this.lat,
    required this.lon,
    required this.messgroesse,
    required this.ueber,
    required this.schwelle,
  });

  final String gewaesserId;
  final String gewaesserName;
  final double lat;
  final double lon;
  final Messgroesse messgroesse;

  /// true = melden, wenn der Wert die Schwelle übersteigt, sonst darunter.
  final bool ueber;
  final double schwelle;

  String get schluessel => '$gewaesserId/${messgroesse.name}/${ueber ? 'u' : 'd'}';

  bool ausgeloest(PegelWert w) {
    final x = w.wert(messgroesse);
    if (x == null) return false;
    return ueber ? x > schwelle : x < schwelle;
  }

  String get beschreibung => trx('{} {} {} {}', [
        messgroesse.titel,
        ueber ? 'über' : 'unter',
        _zahl(schwelle),
        messgroesse.einheit,
      ]);

  Map<String, Object> toJson() => {
        'id': gewaesserId,
        'name': gewaesserName,
        'lat': lat,
        'lon': lon,
        'm': messgroesse.name,
        'ueber': ueber,
        'schwelle': schwelle,
      };

  static PegelAbo? ausJson(Object? j) {
    if (j is! Map) return null;
    final m = Messgroesse.values.where((x) => x.name == j['m']).firstOrNull;
    if (m == null ||
        j['id'] is! String ||
        j['schwelle'] is! num ||
        j['lat'] is! num ||
        j['lon'] is! num) {
      return null;
    }
    return PegelAbo(
      gewaesserId: j['id'] as String,
      gewaesserName: j['name'] as String? ?? '',
      lat: (j['lat'] as num).toDouble(),
      lon: (j['lon'] as num).toDouble(),
      messgroesse: m,
      ueber: j['ueber'] != false,
      schwelle: (j['schwelle'] as num).toDouble(),
    );
  }
}

String _zahl(double x) => x == x.roundToDouble()
    ? x.toStringAsFixed(0)
    : x.toStringAsFixed(1).replaceAll('.', ',');

/// Austauschbare Datenquelle.
abstract class PegelQuelle {
  Future<PegelWert?> laden(String gewaesserId, LatLng ort);
}

/// Quelle über eine URL-Vorlage, die JSON liefert (siehe oben).
class JsonPegelQuelle implements PegelQuelle {
  JsonPegelQuelle(this.vorlage, {http.Client? client})
      : _client = client ?? http.Client();

  final String vorlage;
  final http.Client _client;

  Uri url(String gewaesserId, LatLng ort) => Uri.parse(vorlage
      .replaceAll('{id}', Uri.encodeComponent(gewaesserId))
      .replaceAll('{lat}', ort.latitude.toStringAsFixed(4))
      .replaceAll('{lon}', ort.longitude.toStringAsFixed(4)));

  @override
  Future<PegelWert?> laden(String gewaesserId, LatLng ort) async {
    final antwort = await _client
        .get(url(gewaesserId, ort))
        .timeout(const Duration(seconds: 10));
    if (antwort.statusCode != 200) return null;
    return PegelWert.ausJson(jsonDecode(antwort.body));
  }
}

class PegelDienst {
  PegelDienst._();

  static final instanz = PegelDienst._();

  /// Für Tests: feste Quelle statt Fern-Konfig.
  @visibleForTesting
  PegelQuelle? testQuelle;

  /// Quelle aus der Fern-Konfig (`pegelQuelle`), nur https.
  PegelQuelle? get quelle {
    if (testQuelle != null) return testQuelle;
    final v = fernKonfig.daten.roh['pegelQuelle'];
    if (v is! String || !v.trim().startsWith('https://')) return null;
    return JsonPegelQuelle(v.trim());
  }

  bool get verfuegbar => quelle != null;

  static const _schluessel = 'pegel_abos';

  Future<List<PegelAbo>> abos() async {
    final p = await SharedPreferences.getInstance();
    return [
      for (final s in p.getStringList(_schluessel) ?? const <String>[])
        ?_lesen(s),
    ];
  }

  static PegelAbo? _lesen(String s) {
    try {
      return PegelAbo.ausJson(jsonDecode(s));
    } catch (_) {
      return null;
    }
  }

  Future<void> _speichern(List<PegelAbo> liste) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(
        _schluessel, [for (final a in liste) jsonEncode(a.toJson())]);
  }

  /// Fügt ein Abo hinzu oder ersetzt das gleiche (Gewässer, Größe, Richtung).
  Future<void> abonnieren(PegelAbo abo) async {
    final liste = await abos();
    liste.removeWhere((a) => a.schluessel == abo.schluessel);
    await _speichern([...liste, abo]);
  }

  Future<void> abbestellen(PegelAbo abo) async {
    final liste = await abos();
    liste.removeWhere((a) => a.schluessel == abo.schluessel);
    await _speichern(liste);
  }

  /// Prüft alle Abos (beim Start) und meldet jede Überschreitung höchstens
  /// einmal am Tag über den [Wecker].
  Future<int> pruefen({DateTime? jetzt}) async {
    final q = quelle;
    if (q == null || !funktionAn('pegel')) return 0;
    final heute = jetzt ?? DateTime.now();
    var gemeldet = 0;
    for (final abo in await abos()) {
      try {
        final w = await q.laden(abo.gewaesserId, LatLng(abo.lat, abo.lon));
        if (w == null || !abo.ausgeloest(w)) continue;
        gemeldet++;
        await Wecker.instanz.hinweisEinmal(
          'pegel-${abo.schluessel}-${heute.year}-${heute.month}-${heute.day}',
          trx('🌊 {}: {}', [abo.gewaesserName, abo.messgroesse.titel]),
          trx('Jetzt {} {} – dein Alarm: {}', [
            _zahl(w.wert(abo.messgroesse)!),
            abo.messgroesse.einheit,
            abo.beschreibung,
          ]),
        );
      } catch (e) {
        debugPrint('Pegel ${abo.gewaesserName}: $e');
      }
    }
    return gemeldet;
  }
}

final pegelDienst = PegelDienst.instanz;
