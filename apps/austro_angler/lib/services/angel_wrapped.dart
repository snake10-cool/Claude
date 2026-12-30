import 'zahlen.dart';
import '../models/bundesland.dart';
import '../models/fang.dart';

/// Angel-Wrapped (ab 1.3): Jahresrückblick im Stil von „Spotify Wrapped“ aus
/// den eigenen Fängen. Hier nur die Zahlen – ohne Flutter, für Tests.

/// Ab so vielen Fängen im Jahr gibt es einen Rückblick.
int get wrappedMindestFaenge => zahl('rueckblickAbFaenge');

/// Die Karte auf „Heute“ erscheint vom 1. Dezember bis 31. Jänner.
bool wrappedSaison(DateTime jetzt) => jetzt.month == 12 || jetzt.month == 1;

/// Welches Jahr zuerst gezeigt wird: im Jänner das Vorjahr.
int wrappedStandardJahr(DateTime jetzt) =>
    jetzt.month == 1 ? jetzt.year - 1 : jetzt.year;

/// Eintrag mit Anzahl, z. B. ('hecht', 12).
typedef Spitze = ({String wert, int anzahl});

class AngelWrapped {
  const AngelWrapped({
    required this.jahr,
    required this.faenge,
    required this.arten,
    required this.topArt,
    required this.groesster,
    required this.gewaesser,
    required this.besterMonat,
    required this.koeder,
    required this.angeltage,
    required this.laender,
    required this.zurueckgesetzt,
  });

  final int jahr;

  /// Anzahl Fänge im Jahr.
  final int faenge;

  /// Verschiedene Fischarten.
  final int arten;
  final Spitze? topArt;

  /// Längster Fang (bei gleicher Länge der schwerere), sonst der schwerste.
  final Fang? groesster;
  final Spitze? gewaesser;

  /// Monat 1–12 mit den meisten Fängen.
  final ({int monat, int anzahl})? besterMonat;
  final Spitze? koeder;

  /// Verschiedene Tage mit mindestens einem Fang.
  final int angeltage;

  /// Staaten (z. B. 'AT', 'IT'), häufigste zuerst.
  final List<String> laender;
  final int zurueckgesetzt;

  bool get genug => faenge >= wrappedMindestFaenge;
}

Spitze? _spitze(Iterable<String> werte) {
  final n = <String, int>{};
  for (final w in werte) {
    final k = w.trim();
    if (k.isEmpty) continue;
    n[k] = (n[k] ?? 0) + 1;
  }
  if (n.isEmpty) return null;
  // Bei Gleichstand gewinnt, was zuerst vorkam (stabil).
  final e = n.entries.reduce((a, b) => b.value > a.value ? b : a);
  return (wert: e.key, anzahl: e.value);
}

/// Rechnet den Rückblick für [jahr] aus allen [alle] Fängen.
AngelWrapped angelWrapped(Iterable<Fang> alle, int jahr) {
  final f = [
    for (final x in alle)
      if (x.datum.year == jahr) x,
  ]..sort((a, b) => a.datum.compareTo(b.datum));
  final monate = List.filled(12, 0);
  for (final x in f) {
    monate[x.datum.month - 1]++;
  }
  ({int monat, int anzahl})? besterMonat;
  for (var m = 0; m < 12; m++) {
    if (monate[m] > 0 && (besterMonat == null || monate[m] > besterMonat.anzahl)) {
      besterMonat = (monat: m + 1, anzahl: monate[m]);
    }
  }
  Fang? groesster;
  for (final x in f) {
    final g = groesster;
    if (g == null) {
      groesster = x;
      continue;
    }
    final lx = x.laengeCm ?? 0, lg = g.laengeCm ?? 0;
    if (lx > lg || (lx == lg && (x.gewichtG ?? 0) > (g.gewichtG ?? 0))) {
      groesster = x;
    }
  }
  if (groesster != null &&
      groesster.laengeCm == null &&
      groesster.gewichtG == null) {
    groesster = null;
  }
  final staaten = <String, int>{};
  for (final x in f) {
    final s = Bundesland.ausName(x.bundesland)?.staat;
    if (s != null) staaten[s] = (staaten[s] ?? 0) + 1;
  }
  final laender = staaten.keys.toList()
    ..sort((a, b) => staaten[b]!.compareTo(staaten[a]!));
  return AngelWrapped(
    jahr: jahr,
    faenge: f.length,
    arten: f.map((x) => x.fischId).toSet().length,
    topArt: _spitze(f.map((x) => x.fischId)),
    groesster: groesster,
    gewaesser: _spitze(f.map((x) => x.gewaesser)),
    besterMonat: besterMonat,
    koeder: _spitze(f.map((x) => x.koeder)),
    angeltage: f
        .map((x) => DateTime(x.datum.year, x.datum.month, x.datum.day))
        .toSet()
        .length,
    laender: laender,
    zurueckgesetzt: f.where((x) => x.zurueckgesetzt).length,
  );
}

/// Jahre mit Fängen, neueste zuerst (mindestens [standard]).
List<int> wrappedJahre(Iterable<Fang> alle, int standard) =>
    ({standard, for (final f in alle) f.datum.year}.toList()
      ..sort((a, b) => b.compareTo(a)));
