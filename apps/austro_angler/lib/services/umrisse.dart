import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Umrisse aller Gewässer (tools/geometrie_holen.py), damit man auf der
/// Karte irgendwo auf den See oder Bach tippen kann.
class Umrisse {
  Umrisse._(this._namen, this._teile, this._istFlaeche, this._gitter);

  /// Schlüssel je Gewässer ("ID|Bezirk" bzw. ID).
  final List<String> _namen;

  /// Je Gewässer: Linien bzw. Ringe als [lat, lon, ...] in 1/100000 Grad.
  final List<List<Int32List>> _teile;
  final List<bool> _istFlaeche;

  /// Zelle -> Stellen: (Gewässer, Teil, Punkt).
  final Map<int, List<(int, int, int)>> _gitter;

  late final Map<String, int> _nummer = {
    for (var i = 0; i < _namen.length; i++) _namen[i]: i,
  };

  static const _zelle = 2000; // 0,02 Grad

  static int _k(int lat, int lon) => (lat ~/ _zelle) * 100000 + lon ~/ _zelle;

  factory Umrisse.aus(Map<String, dynamic> daten) {
    final namen = <String>[];
    final teile = <List<Int32List>>[];
    final flaeche = <bool>[];
    final gitter = <int, List<(int, int, int)>>{};
    for (final art in ['f', 'l']) {
      for (final e in (daten[art] as Map? ?? const {}).entries) {
        final g = namen.length;
        namen.add(e.key as String);
        flaeche.add(art == 'f');
        final liste = <Int32List>[];
        for (final roh in e.value as List) {
          final d = roh as List;
          final p = Int32List(d.length);
          var lat = 0, lon = 0;
          for (var i = 0; i + 1 < d.length; i += 2) {
            lat += d[i] as int;
            lon += d[i + 1] as int;
            p[i] = lat;
            p[i + 1] = lon;
          }
          final t = liste.length;
          liste.add(p);
          if (art == 'f') {
            // Fläche: in alle Zellen des Rechtecks eintragen.
            var s = 1 << 30, w = 1 << 30, n = 0, o = 0;
            for (var i = 0; i + 1 < p.length; i += 2) {
              s = min(s, p[i]);
              n = max(n, p[i]);
              w = min(w, p[i + 1]);
              o = max(o, p[i + 1]);
            }
            for (var a = s ~/ _zelle; a <= n ~/ _zelle; a++) {
              for (var b = w ~/ _zelle; b <= o ~/ _zelle; b++) {
                (gitter[a * 100000 + b] ??= []).add((g, t, -1));
              }
            }
          } else {
            for (var i = 0; i + 3 < p.length; i += 2) {
              for (var a = min(p[i], p[i + 2]) ~/ _zelle;
                  a <= max(p[i], p[i + 2]) ~/ _zelle;
                  a++) {
                for (var b = min(p[i + 1], p[i + 3]) ~/ _zelle;
                    b <= max(p[i + 1], p[i + 3]) ~/ _zelle;
                    b++) {
                  (gitter[a * 100000 + b] ??= []).add((g, t, i));
                }
              }
            }
          }
        }
        teile.add(liste);
      }
    }
    return Umrisse._(namen, teile, flaeche, gitter);
  }

  /// Das angetippte Gewässer: eine Fläche, in der der Punkt liegt (die
  /// kleinste gewinnt), sonst das nächste innerhalb von [meter].
  String? treffer(double lat, double lon, double meter,
      {bool Function(String schluessel)? erlaubt}) {
    final y = (lat * 1e5).round(), x = (lon * 1e5).round();
    const mProEinheit = 1.11320;
    final lonFaktor = cos(lat * pi / 180);
    final reichweite = (meter / mProEinheit).round();
    final gesehen = <int, bool>{};
    bool darf(int g) =>
        gesehen[g] ??= erlaubt == null || erlaubt(_namen[g]);

    int? flaeche;
    var kleinste = double.infinity;
    int? nah;
    var abstand = meter;

    void pruefe(int g, Int32List p, int i) {
      final ax = (p[i + 1] - x) * lonFaktor, ay = (p[i] - y).toDouble();
      final bx = (p[i + 3] - x) * lonFaktor, by = (p[i + 2] - y).toDouble();
      final dx = bx - ax, dy = by - ay;
      final laenge = dx * dx + dy * dy;
      final t = laenge == 0
          ? 0.0
          : (-(ax * dx + ay * dy) / laenge).clamp(0.0, 1.0);
      final px = ax + t * dx, py = ay + t * dy;
      final d = sqrt(px * px + py * py) * mProEinheit;
      if (d < abstand && darf(g)) {
        abstand = d;
        nah = g;
      }
    }

    final breite = (reichweite / lonFaktor).round();
    for (var a = (y - reichweite) ~/ _zelle;
        a <= (y + reichweite) ~/ _zelle;
        a++) {
      for (var b = (x - breite) ~/ _zelle; b <= (x + breite) ~/ _zelle; b++) {
        for (final (g, t, i) in _gitter[a * 100000 + b] ?? const <(int, int, int)>[]) {
          final p = _teile[g][t];
          if (i >= 0) {
            pruefe(g, p, i);
            continue;
          }
          if (_k(y, x) == a * 100000 + b && _innen(p, y, x) && darf(g)) {
            final f = _groesse(p);
            if (f < kleinste) {
              kleinste = f;
              flaeche = g;
            }
          }
          // Knapp neben dem Ufer zählt auch.
          for (var j = 0; j + 3 < p.length; j += 2) {
            pruefe(g, p, j);
          }
        }
      }
    }
    final g = flaeche ?? nah;
    return g == null ? null : _namen[g];
  }

  static bool _innen(Int32List p, int y, int x) {
    var innen = false;
    for (var i = 0, j = p.length - 2; i + 1 < p.length; j = i, i += 2) {
      if ((p[i] > y) != (p[j] > y) &&
          x < (p[j + 1] - p[i + 1]) * (y - p[i]) / (p[j] - p[i]) + p[i + 1]) {
        innen = !innen;
      }
    }
    return innen;
  }

  static double _groesse(Int32List p) {
    var summe = 0.0;
    for (var i = 0, j = p.length - 2; i + 1 < p.length; j = i, i += 2) {
      summe += (p[j + 1] - p[i + 1]) * ((p[j] + p[i]) / 2);
    }
    return summe.abs();
  }

  /// Linien bzw. Ringe eines Gewässers zum Hervorheben.
  ({bool flaeche, List<List<(double, double)>> teile})? form(
      String schluessel) {
    final g = _nummer[schluessel];
    if (g == null) return null;
    return (
      flaeche: _istFlaeche[g],
      teile: [
        for (final p in _teile[g])
          [
            for (var i = 0; i + 1 < p.length; i += 2)
              (p[i] / 1e5, p[i + 1] / 1e5),
          ],
      ],
    );
  }

  static Future<Umrisse?>? _laden;

  /// Lädt die Umrisse einmal; `null`, wenn das nicht geht.
  static Future<Umrisse?> laden() => _laden ??= () async {
        try {
          final d = await rootBundle.load('assets/daten/geometrie.json.gz');
          return await compute(_bauen, d.buffer.asUint8List());
        } catch (e) {
          debugPrint('Umrisse nicht geladen: $e');
          return null;
        }
      }();
}

Umrisse _bauen(Uint8List bytes) => Umrisse.aus(
    jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, dynamic>);
