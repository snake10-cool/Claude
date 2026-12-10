import 'dart:math';

import '../data/fische.dart';
import '../data/gewicht.dart';
import '../data/groessen.dart';
import '../models/bundesland.dart';
import '../models/fang.dart';

/// Ergebnis der automatischen Fang-Prüfung.
enum Pruefstufe {
  /// Alles glaubwürdig.
  ok,

  /// Ungewöhnlich, zählt aber – mit Foto voll, ohne Foto gar nicht.
  verdaechtig,

  /// Zählt nicht für Rangliste und Gewinne (z. B. Tippfehler).
  ungueltig,
}

class Pruefung {
  const Pruefung(this.stufe, this.gruende);
  final Pruefstufe stufe;

  /// Deutsche Gründe (für Admin-Ansicht und Hinweis an den Angler).
  final List<String> gruende;

  bool get zaehlt => stufe != Pruefstufe.ungueltig;
}

/// Prüft einen Fang automatisch auf Glaubwürdigkeit – damit niemand jeden
/// Fang von Hand durchsehen muss. Nur die Top 10 eines Monats schaut sich
/// der Admin noch an (mit Foto).
Pruefung fangPruefen(Fang f, {DateTime? jetzt}) {
  jetzt ??= DateTime.now();
  final grob = <String>[];
  final auffaellig = <String>[];
  final g = fischGroessen[f.fischId];
  final l = f.laengeCm;

  if (f.datum.isAfter(jetzt.add(const Duration(days: 1)))) {
    grob.add('Datum liegt in der Zukunft');
  }
  if (l != null) {
    if (l < 2) grob.add('Länge unter 2 cm');
    if (g != null) {
      if (l > g.$2) {
        grob.add('Länger als der bekannte Rekord (${g.$2} cm)');
      } else if (l > g.$2 * 0.85) {
        auffaellig.add('Nahe am Rekord');
      }
    }
  }
  if (l != null && f.gewichtG != null && f.gewichtG! > 0) {
    final erwartet = gewichtSchaetzen(f.fischId, l);
    if (erwartet != null && erwartet > 0) {
      final v = f.gewichtG! / erwartet;
      if (v < 0.2 || v > 5) {
        grob.add('Gewicht passt nicht zur Länge');
      } else if (v < 0.45 || v > 2.2) {
        auffaellig.add('Gewicht ungewöhnlich für die Länge');
      }
    }
  }
  final fisch = fischById(f.fischId);
  if (fisch != null && fisch.ausgestorben) {
    auffaellig.add('Art gilt als ausgestorben');
  }
  if (auffaellig.isNotEmpty && !f.hatFoto) {
    grob.add('Ungewöhnlicher Fang ohne Foto');
  }
  if (grob.isNotEmpty) return Pruefung(Pruefstufe.ungueltig, [...grob, ...auffaellig]);
  if (auffaellig.isNotEmpty) return Pruefung(Pruefstufe.verdaechtig, auffaellig);
  return const Pruefung(Pruefstufe.ok, []);
}

/// Wie schwer es in einem Monat ist, überhaupt zu fangen (Winter zählt mehr).
const monatsStaerke = <int, double>{
  1: 1.4, 2: 1.35, 3: 1.15, 4: 1.0, 5: 1.0, 6: 1.0, //
  7: 1.05, 8: 1.1, 9: 1.0, 10: 1.0, 11: 1.15, 12: 1.35,
};

/// Punkte für einen Fang. Gleich fair für alle Länder: gerechnet wird
/// relativ zur Art (Länge ÷ typische Länge), nicht in absoluten cm.
///
/// [anteilImGewaesser]: Anteil dieser Art an allen Fängen im Gewässer
/// (0–1), falls bekannt – seltene Arten im Gewässer zählen mehr.
///
/// Punkte werden nie angezeigt als „Note“ für einen Fang – sie entscheiden
/// nur im Hintergrund die Reihenfolge der Rangliste.
int fangPunkte(Fang f, {double? anteilImGewaesser, DateTime? jetzt}) {
  final p = fangPruefen(f, jetzt: jetzt);
  if (!p.zaehlt) return 0;
  final g = fischGroessen[f.fischId] ?? (30, 100, 2);

  // Geschont / untermaßig / geschützt zählt nur, wenn zurückgesetzt.
  if (!f.zurueckgesetzt && !_entnahmeErlaubt(f)) return 0;

  final basis = 10.0 + 5 * (g.$3 - 1); // 10 … 30
  final l = f.laengeCm;
  final groesse = l == null
      ? 0.5
      : pow((l / g.$1).clamp(0.3, 2.2), 1.5).toDouble(); // typisch = 1
  final monat = monatsStaerke[f.datum.month] ?? 1.0;
  final gewaesser = anteilImGewaesser == null
      ? 1.0
      : anteilImGewaesser < 0.05
          ? 1.3
          : anteilImGewaesser < 0.15
              ? 1.15
              : 1.0;
  final foto = f.hatFoto ? 1.0 : 0.5;
  final zurueck = f.zurueckgesetzt ? 1.1 : 1.0;
  return max(1, (basis * groesse * monat * gewaesser * foto * zurueck).round());
}

bool _entnahmeErlaubt(Fang f) {
  final fisch = fischById(f.fischId);
  final land = Bundesland.ausName(f.bundesland);
  if (fisch == null) return true;
  if (fisch.geschuetzt) return false;
  if (land == null) return true;
  final r = fisch.regel(land);
  if (r.istGeschont(f.datum) == true) return false;
  if (r.mindestmassCm != null &&
      f.laengeCm != null &&
      f.laengeCm! < r.mindestmassCm!) {
    return false;
  }
  return true;
}

/// Höchstens so viele Fänge pro Tag zählen (gegen Massen-Einträge).
const maxFaengeProTag = 10;

/// Summe der Punkte eines Anglers: doppelte Einträge (gleiche Art, Länge,
/// Tag) zählen einmal, pro Tag nur die besten [maxFaengeProTag].
int punkteSumme(Iterable<Fang> faenge, {DateTime? jetzt}) {
  final gesehen = <String>{};
  final proTag = <String, List<int>>{};
  for (final f in faenge) {
    final tag = '${f.datum.year}-${f.datum.month}-${f.datum.day}';
    if (!gesehen.add('$tag|${f.fischId}|${f.laengeCm}')) continue;
    proTag.putIfAbsent(tag, () => []).add(fangPunkte(f, jetzt: jetzt));
  }
  var summe = 0;
  for (final l in proTag.values) {
    l.sort((a, b) => b - a);
    summe += l.take(maxFaengeProTag).fold(0, (a, b) => a + b);
  }
  return summe;
}

/// Größter gültiger Fang pro Art (für den cm-Tab der Rangliste).
Map<String, double> groessteProArt(Iterable<Fang> faenge, {DateTime? jetzt}) {
  final m = <String, double>{};
  for (final f in faenge) {
    final l = f.laengeCm;
    if (l == null || !fangPruefen(f, jetzt: jetzt).zaehlt) continue;
    if (l > (m[f.fischId] ?? 0)) m[f.fischId] = l;
  }
  return m;
}
