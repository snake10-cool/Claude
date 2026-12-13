import 'dart:math';

import '../data/fische.dart';
import '../data/fragen.dart';
import '../data/gewaesser.dart';
import '../models/bundesland.dart';
import '../models/fisch.dart';
import 'fern_konfig.dart';

/// Prüfungstrainer für alle Bundesländer (ab 1.6, Schalter
/// `pruefungstrainer`).
///
/// Fragenkatalog je Land:
/// * allgemeine Fragen (Fischkunde, Gewässer, Geräte, Tierschutz),
/// * Rechtsfragen nur, wenn sie für das Land stimmen (OÖ-Fragen nur für OÖ,
///   Bayern eigene, Südtirol/Trentino keine österreichischen),
/// * aus den Regeln der App erzeugte Fragen zu Schonzeit und Brittelmaß
///   des Landes (so aktuell wie die App-Daten).

/// Fisch-IDs, zu denen Regel-Fragen erzeugt werden (bekannte Arten zuerst).
const _regelFische = [
  'hecht', 'zander', 'bachforelle', 'aesche', 'huchen', 'seeforelle',
  'regenbogenforelle', 'karpfen', 'schleie', 'barbe', 'nase', 'seesaibling',
  'bachsaibling', 'wels', 'aitel', 'reinanke', 'flussbarsch', 'aal',
  'brachse', 'rapfen', 'aalrutte', 'marmorierte_forelle', 'sterlet',
  'perlfisch', 'frauennerfling', 'koppe', 'bitterling',
];

bool _nurOberoesterreich(Frage f) =>
    f.text.contains('OÖ') || f.text.contains('Oberösterreich');

String _kurz(Fisch f) => f.name.split(' (').first;

/// Erzeugt Fragen zu Brittelmaß und Schonzeit für [land] aus den App-Regeln.
/// Nur eindeutige Regeln (ohne Zusatzhinweis), Falschantworten aus anderen
/// Werten. [zufall] fest für Tests.
List<Frage> regelFragen(Bundesland land, {Random? zufall}) {
  final r = zufall ?? Random(land.index);
  final regeln = <Fisch, Regel>{};
  for (final id in _regelFische) {
    final f = fischById(id);
    if (f == null) continue;
    final regel = f.regel(land);
    if (regel.unbekannt || regel.hinweis != null) continue;
    regeln[f] = regel;
  }
  final ergebnis = <Frage>[];
  const quelle = 'Laut den Regeln in der App (Stand der App-Daten) – vor dem '
      'Angeln immer die aktuelle Verordnung prüfen.';

  // Brittelmaß
  for (final e in regeln.entries) {
    final mass = e.value.mindestmassCm;
    if (mass == null || e.value.ganzjaehrigGeschont) continue;
    final falsch = <int>{
      for (final d in [-15, -10, -5, 5, 10, 15, 20])
        if (mass + d >= 10) mass + d,
    }.toList()
      ..shuffle(r);
    if (falsch.length < 3) continue;
    ergebnis.add(Frage(
      'Recht ${land.name}',
      'Welches Brittelmaß gilt in ${land.name} für die Art „${_kurz(e.key)}“?',
      ['$mass cm', for (final x in falsch.take(3)) '$x cm'],
      '${_kurz(e.key)}: $mass cm in ${land.name}. $quelle',
    ));
  }

  // Schonzeit
  final texte = {
    for (final e in regeln.entries)
      if (e.value.von != null && !e.value.ganzjaehrigGeschont)
        e.key: e.value.schonzeitText,
  };
  final alleTexte = texte.values.toSet();
  for (final e in texte.entries) {
    final andere = (alleTexte.toList()..remove(e.value))..shuffle(r);
    if (andere.length < 3) continue;
    ergebnis.add(Frage(
      'Recht ${land.name}',
      'Wann ist die Art „${_kurz(e.key)}“ in ${land.name} geschont?',
      [e.value, ...andere.take(3)],
      '${_kurz(e.key)}: Schonzeit ${e.value} in ${land.name}. $quelle',
    ));
  }

  // Ganzjährig geschont
  final ganz = [
    for (final e in regeln.entries)
      if (e.value.ganzjaehrigGeschont) e.key,
  ];
  final nicht = [
    for (final e in regeln.entries)
      if (!e.value.ganzjaehrigGeschont) e.key,
  ]..shuffle(r);
  if (ganz.isNotEmpty && nicht.length >= 3) {
    final f = ganz[r.nextInt(ganz.length)];
    ergebnis.add(Frage(
      'Recht ${land.name}',
      'Welcher dieser Fische ist in ${land.name} ganzjährig geschont?',
      [_kurz(f), for (final x in nicht.take(3)) _kurz(x)],
      '${_kurz(f)} darf in ${land.name} das ganze Jahr nicht entnommen '
          'werden. $quelle',
    ));
  }

  // Landesverband
  final verband = landesverbaende[land];
  if (verband != null) {
    final andere = [
      for (final v in landesverbaende.entries)
        if (v.key != land) v.value.$1,
    ]..shuffle(r);
    ergebnis.add(Frage(
      'Recht ${land.name}',
      'Welcher Verband ist für die Fischerei in ${land.name} zuständig?',
      [verband.$1, ...andere.take(3)],
      'Beim ${verband.$1} gibt es Infos zu Fischerkarte und Prüfung.',
    ));
  }
  // Nur Fragen mit 4 verschiedenen Antworten.
  return [
    for (final f in ergebnis)
      if (f.antworten.length == 4 && f.antworten.toSet().length == 4) f,
  ];
}

/// Fragenkatalog des Prüfungstrainers für [land].
List<Frage> trainerFragen(Bundesland land) {
  final basis = aktuelleFragen(null, land);
  final oesterreich = land.staat == 'AT';
  return [
    for (final f in basis)
      if (!(_nurOberoesterreich(f) && land != Bundesland.ooe) &&
          !(f.thema == 'Recht' && !oesterreich))
        f,
    ...pruefungsfragenAllgemein,
    ...regelFragen(land),
  ];
}

/// Einstellungen der Prüfungs-Simulation.
typedef PruefungsRegel = ({int fragen, Duration zeit, double grenze});

/// Standard: 25 Fragen, 15 Minuten, 80 %. Aus der Fern-Konfig je Land
/// änderbar: `pruefungsRegeln: {'Tirol': {fragen: 30, minuten: 20,
/// grenze: 0.75}}`.
PruefungsRegel pruefungsRegel(Bundesland land, [Map<String, dynamic>? roh]) {
  const standard = (fragen: 25, zeit: Duration(minutes: 15), grenze: 0.8);
  final alle = (roh ?? fernKonfig.daten.roh)['pruefungsRegeln'];
  final e = alle is Map ? alle[land.name] : null;
  if (e is! Map) return standard;
  final fragen = e['fragen'], minuten = e['minuten'], grenze = e['grenze'];
  return (
    fragen: fragen is int && fragen >= 5 && fragen <= 100
        ? fragen
        : standard.fragen,
    zeit: minuten is num && minuten >= 1 && minuten <= 180
        ? Duration(minutes: minuten.toInt())
        : standard.zeit,
    grenze: grenze is num && grenze > 0 && grenze <= 1
        ? grenze.toDouble()
        : standard.grenze,
  );
}

/// Bestanden, wenn mindestens [grenze] (aufgerundet) richtig sind.
bool bestanden(int richtig, int gesamt, double grenze) =>
    richtig >= (gesamt * grenze).ceil();
