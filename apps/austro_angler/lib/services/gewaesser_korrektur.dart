import 'package:latlong2/latlong.dart';

import '../models/gewaesser.dart';

/// Änderung an einem Gewässer aus der Ferne (`konfig/app` → `gewaesser`).
/// Schlüssel: Gewässer-ID oder `ID|Bezirk` (Flüsse aus OpenStreetMap).
/// Jedes Feld ist freiwillig; `null` = unverändert.
class GewaesserKorrektur {
  const GewaesserKorrektur({
    this.position,
    this.hinweis,
    this.text,
    this.fische,
    this.preise,
    this.kauf,
    this.url,
    this.stand,
    this.gruen,
    this.regeln,
  });

  final LatLng? position;
  final String? hinweis, text, kauf, url, stand;
  final List<String>? fische;
  final List<Preis>? preise;

  /// Grünes Häkchen setzen (true) oder wegnehmen (false).
  final bool? gruen;

  /// Abweichende Schonzeiten/Maße je Fisch-ID.
  final Map<dynamic, dynamic>? regeln;

  /// Unbrauchbare Felder werden übersprungen; nichts Brauchbares = `null`.
  static GewaesserKorrektur? aus(Map<dynamic, dynamic> v) {
    String? wort(String k) =>
        v[k] is String && (v[k] as String).trim().isNotEmpty
            ? (v[k] as String).trim()
            : null;
    final lat = v['lat'], lon = v['lon'];
    final f = v['fische'], p = v['preise'];
    final k = GewaesserKorrektur(
      position:
          lat is num && lon is num && lat.abs() <= 90 && lon.abs() <= 180
              ? LatLng(lat.toDouble(), lon.toDouble())
              : null,
      hinweis: wort('hinweis'),
      text: wort('text'),
      kauf: wort('kauf'),
      url: wort('url'),
      stand: wort('stand'),
      fische: f is List ? f.whereType<String>().toList() : null,
      preise: p is Map
          ? [
              for (final e in p.entries)
                if (e.key is String && e.value is num)
                  Preis(e.key as String, (e.value as num).toDouble()),
            ]
          : null,
      gruen: v['gruen'] is bool ? v['gruen'] as bool : null,
      regeln: v['regeln'] is Map ? v['regeln'] as Map : null,
    );
    final leer = [
      k.position, k.hinweis, k.text, k.kauf, k.url, k.stand, k.fische,
      k.preise, k.gruen, k.regeln,
    ].every((x) => x == null);
    return leer ? null : k;
  }
}
