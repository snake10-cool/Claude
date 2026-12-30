import '../services/zahlen.dart';
import 'dart:math';

import '../models/bundesland.dart';
import '../models/gewaesser.dart';
import 'groessen.dart';

// ── Seltenheit nach Gewässer ──
//
// Wie selten ist eine Art *genau in diesem Gewässer*? Drei Ebenen:
//  1. Häufigkeit im Bundesland ([landHaeufigkeit]).
//  2. Häufigkeit im konkreten Gewässer: für bekannte Gewässer aus Fachquellen
//     ([gewaesserHaeufigkeit]), sonst aus dem Gewässertyp ([typHaeufigkeit])
//     – jeweils begrenzt durch das Bundesland.
//  3. Echte Fänge der Community an diesem Gewässer (siehe `seltenheit.dart`),
//     die die Schätzung mit jedem Fang genauer machen.
//
// Ergebnis ist der *Anteil* der Art an allen Fischen im Gewässer und daraus
// ein Faktor: durchschnittliche Art = 1, sehr seltene bis 2,5, Massenfisch
// bis 0,6.

/// Häufigkeit jeder Fischart je Bundesland (0 = kommt nicht vor, 1 = sehr
/// selten … 5 = sehr häufig). Reihenfolge: W, NÖ, B, OÖ, S, St, K, T, V.
/// Zusammengestellt aus den Verbreitungsangaben der Roten Liste Österreich,
/// Landesfischereiverbänden und Gewässerberichten (GZÜV). Ohne Gewähr.
const landHaeufigkeit = <String, String>{
  'marmorierte_forelle': '000000000',
  'bachforelle': '242455555',
  'regenbogenforelle': '343444444',
  'seeforelle': '010332233',
  'bachsaibling': '020233343',
  'seesaibling': '010333232',
  'aesche': '131333332',
  'huchen': '010112110',
  'reinanke': '010442433',
  'hecht': '444433422',
  'zander': '444323412',
  'flussbarsch': '555544534',
  'wels': '444313311',
  'aalrutte': '231332333',
  'karpfen': '555545533',
  'schleie': '444434422',
  'brachse': '555433423',
  'barbe': '342423311',
  'nase': '231312211',
  'aitel': '555545534',
  'rapfen': '332211100',
  'rotauge': '555544534',
  'rotfeder': '445434423',
  'laube': '555434423',
  'seelaube': '000220000',
  'giebel': '444323312',
  'karausche': '223212211',
  'perlfisch': '000110000',
  'kaulbarsch': '333212212',
  'aal': '333222312',
  'koppe': '131444444',
  'elritze': '020344444',
  'sterlet': '110100000',
  'bachneunauge': '011112111',
  'ukr_bachneunauge': '011001000',
  'stroemer': '010111111',
  'hasel': '332322212',
  'nerfling': '221101100',
  'frauennerfling': '110100000',
  'zobel': '221100000',
  'zope': '221100000',
  'guester': '444312211',
  'russnase': '221201101',
  'sichling': '112000000',
  'schneider': '122102100',
  'gruendling': '344434423',
  'weissflossengruendling': '221101100',
  'kesslergruendling': '110000000',
  'steingressling': '010100000',
  'bitterling': '223101100',
  'moderlieschen': '122212211',
  'semling': '000001100',
  'graskarpfen': '333212211',
  'silberkarpfen': '222101100',
  'marmorkarpfen': '222101100',
  'blaubandbaerbling': '333323322',
  'sonnenbarsch': '333212311',
  'forellenbarsch': '111111211',
  'zwergwels': '222101100',
  'schlammpeitzger': '112101101',
  'steinbeisser': '122101100',
  'goldsteinbeisser': '110100000',
  'schmerle': '232434433',
  'streber': '110101100',
  'zingel': '110101100',
  'schraetzer': '110100000',
  'donaukaulbarsch': '110100000',
  'wolgazander': '110000000',
  'hundsfisch': '010000000',
  'stichling': '222211112',
  'schwarzmundgrundel': '541300000',
  'kesslergrundel': '431200000',
  'marmorgrundel': '222100000',
  'hausen': '000000000',
  'waxdick': '110000000',
  'glattdick': '010000000',
  'sternhausen': '000000000',
  'sandfelchen': '000000002',
  'kleine_maraene': '000211200',
  'namaycush': '000011010',
  'goldfisch': '332222222',
  'flussgrundel': '221100000',
  'nackthalsgrundel': '221100000',
  'neunstachler': '011000000',
};

const _donau = {
  'brachse': 5, 'rotauge': 5, 'laube': 5, 'aitel': 5,
  'schwarzmundgrundel': 5, 'kesslergrundel': 4, 'flussbarsch': 4,
  'zander': 4, 'barbe': 4, 'wels': 4, 'karpfen': 4, 'guester': 4,
  'nase': 3, 'hecht': 3, 'rapfen': 3, 'kaulbarsch': 3, 'gruendling': 3,
  'aalrutte': 2, 'nerfling': 2, 'zobel': 2, 'zope': 2, 'russnase': 2,
  'weissflossengruendling': 2, 'marmorgrundel': 2, 'flussgrundel': 2,
  'aal': 2, 'huchen': 1, 'sterlet': 1, 'sichling': 1, 'wolgazander': 1,
  'streber': 1, 'zingel': 1, 'schraetzer': 1, 'donaukaulbarsch': 1,
  'kesslergruendling': 1,
};

const _voralpenfluss = {
  'bachforelle': 4, 'regenbogenforelle': 4, 'aitel': 4, 'aesche': 3,
  'barbe': 3, 'koppe': 3, 'schmerle': 3, 'gruendling': 3, 'nase': 2,
  'hecht': 2, 'aalrutte': 2, 'huchen': 1,
};

const _forellenfluss = {
  'bachforelle': 5, 'regenbogenforelle': 4, 'koppe': 4, 'aesche': 3,
  'schmerle': 3, 'elritze': 3, 'aitel': 2,
};

const _tieflandfluss = {
  'brachse': 5, 'rotauge': 5, 'laube': 5, 'hecht': 4, 'zander': 4,
  'wels': 4, 'karpfen': 4, 'aitel': 4, 'flussbarsch': 4, 'guester': 4,
  'rapfen': 3, 'schleie': 3, 'barbe': 3, 'nerfling': 2, 'karausche': 2,
  'bitterling': 2, 'aal': 2, 'nase': 2, 'schlammpeitzger': 1,
};

const _alpensee = {
  'reinanke': 5, 'flussbarsch': 4, 'rotauge': 4, 'seesaibling': 3,
  'hecht': 3, 'brachse': 3, 'elritze': 3, 'koppe': 3, 'seeforelle': 2,
  'aalrutte': 2,
};

final _salzkammergutsee = {
  ..._alpensee,
  'aitel': 3, 'seelaube': 2, 'karpfen': 2, 'schleie': 2, 'perlfisch': 1,
};

const _kaerntnersee = {
  'flussbarsch': 5, 'rotauge': 5, 'hecht': 4, 'karpfen': 4, 'reinanke': 4,
  'brachse': 4, 'rotfeder': 4, 'zander': 3, 'wels': 3, 'schleie': 3,
  'aal': 2, 'aalrutte': 2,
};

/// Häufigkeit (1–5) in bekannten Gewässern, Schlüssel wie in
/// `bekannte_fische.dart`. Arten, die dort stehen, hier aber fehlen,
/// bekommen die Häufigkeit des Bundeslands.
final gewaesserHaeufigkeit = <String, Map<String, int>>{
  'donau': _donau,
  'inn': {
    ..._voralpenfluss, 'brachse': 3, 'rotauge': 3, 'zander': 2, 'wels': 2,
    'karpfen': 2, 'rapfen': 1, //
  },
  'salzach': _voralpenfluss,
  'traun': {..._voralpenfluss, 'seeforelle': 1},
  'enns': {..._voralpenfluss, 'zander': 2, 'brachse': 2},
  'mur': {..._voralpenfluss, 'huchen': 2},
  'drau': {
    ..._voralpenfluss, 'zander': 3, 'wels': 3, 'karpfen': 3, 'brachse': 3,
    'flussbarsch': 3, 'rotauge': 3, //
  },
  'march': _tieflandfluss,
  'thaya': _tieflandfluss,
  'ybbs': {..._voralpenfluss, 'huchen': 2},
  'erlauf': _voralpenfluss,
  'traisen': _voralpenfluss,
  'gail': {..._voralpenfluss, 'huchen': 2},
  'gurk': {..._voralpenfluss, 'huchen': 2},
  'steyr': _voralpenfluss,
  'lavant': _forellenfluss,
  'möll': _forellenfluss,
  'isel': _forellenfluss,
  'ziller': _forellenfluss,
  'lech': _forellenfluss,
  'ill': {..._forellenfluss, 'seeforelle': 1},
  'alm': _forellenfluss,
  'saalach': _forellenfluss,
  'lammer': _forellenfluss,
  'neusiedler see': {
    'brachse': 5, 'laube': 5, 'giebel': 5, 'zander': 4, 'karpfen': 4,
    'rotauge': 4, 'rotfeder': 4, 'flussbarsch': 4, 'guester': 4, 'hecht': 3,
    'wels': 3, 'aal': 2, 'schleie': 2, 'sichling': 2,
  },
  'bodensee': {
    'reinanke': 5, 'flussbarsch': 5, 'rotauge': 5, 'brachse': 4,
    'sandfelchen': 3, 'hecht': 3, 'aalrutte': 3, 'kaulbarsch': 3,
    'seeforelle': 2, 'seesaibling': 2, 'zander': 2, 'karpfen': 2,
    'schleie': 2, 'wels': 2, 'aal': 1,
  },
  'traunsee': _salzkammergutsee,
  'wolfgangsee': _salzkammergutsee,
  'hallstätter see': _salzkammergutsee,
  'irrsee': {
    'rotauge': 5, 'hecht': 4, 'karpfen': 4, 'schleie': 4, 'flussbarsch': 4,
    'brachse': 4, 'zander': 3, 'reinanke': 3, 'aalrutte': 2,
  },
  'grundlsee': _alpensee,
  'altausseer see': _alpensee,
  'wörthersee': _kaerntnersee,
  'millstätter see': {..._kaerntnersee, 'reinanke': 5, 'seeforelle': 2},
  'ossiacher see': _kaerntnersee,
  'weißensee': {
    'flussbarsch': 5, 'reinanke': 4, 'hecht': 4, 'rotauge': 4, 'karpfen': 3,
    'schleie': 3, 'seesaibling': 2, 'aalrutte': 2, 'seeforelle': 1,
  },
  'faaker see': _kaerntnersee,
  'klopeiner see': _kaerntnersee,
  'achensee': _alpensee,
  'plansee': _alpensee,
  'zeller see': {
    'rotauge': 5, 'hecht': 4, 'reinanke': 4, 'flussbarsch': 4, 'karpfen': 3,
    'schleie': 3, 'aalrutte': 2, 'seeforelle': 1,
  },
  'attersee': {
    ..._salzkammergutsee, 'rotauge': 5, 'seesaibling': 2, 'zander': 1, //
  },
  'mondsee': {
    'reinanke': 4, 'flussbarsch': 5, 'rotauge': 5, 'hecht': 4, 'brachse': 4,
    'zander': 3, 'karpfen': 3, 'schleie': 3, 'aalrutte': 2, 'seeforelle': 1,
    'seesaibling': 2, 'perlfisch': 1, 'seelaube': 2, 'wels': 2,
  },
  'fuschlsee': {..._alpensee, 'seesaibling': 3, 'hecht': 3},
  'mattsee': {
    'rotauge': 5, 'flussbarsch': 5, 'hecht': 4, 'brachse': 4, 'reinanke': 3,
    'zander': 3, 'karpfen': 3, 'schleie': 3, 'wels': 2, 'aalrutte': 2,
  },
  'obertrumer see': {
    'rotauge': 5, 'flussbarsch': 5, 'hecht': 4, 'brachse': 4, 'reinanke': 3,
    'zander': 3, 'karpfen': 3, 'schleie': 3, 'wels': 2, 'aalrutte': 2,
  },
  'wallersee': {
    'rotauge': 5, 'flussbarsch': 5, 'brachse': 5, 'hecht': 4, 'zander': 3,
    'karpfen': 3, 'schleie': 3, 'wels': 2, 'reinanke': 2, 'aalrutte': 2,
  },
  'keutschacher see': _kaerntnersee,
  'längsee': _kaerntnersee,
  'stubenbergsee': {
    'karpfen': 5, 'rotauge': 5, 'flussbarsch': 4, 'hecht': 3, 'zander': 3,
    'schleie': 3, 'wels': 2, 'brachse': 3,
  },
  'erlaufsee': _alpensee,
  'lunzer see': _alpensee,
};

/// Typische Häufigkeit je Gewässertyp (für Gewässer ohne Fachquelle).
const typHaeufigkeit = <GewaesserTyp, Map<String, int>>{
  GewaesserTyp.bach: {
    'bachforelle': 5, 'koppe': 4, 'regenbogenforelle': 3, 'elritze': 3,
    'schmerle': 3, 'aitel': 2, 'aesche': 2, 'gruendling': 2,
  },
  GewaesserTyp.fluss: {
    'aitel': 5, 'barbe': 4, 'brachse': 4, 'rotauge': 4, 'flussbarsch': 4,
    'gruendling': 3, 'hecht': 3, 'zander': 3, 'laube': 3, 'nase': 2,
    'aesche': 2, 'wels': 2, 'bachforelle': 2, 'huchen': 1,
  },
  GewaesserTyp.kanal: {
    'rotauge': 5, 'aitel': 4, 'flussbarsch': 4, 'karpfen': 4, 'laube': 4,
    'hecht': 3, 'brachse': 3, 'zander': 2,
  },
  GewaesserTyp.see: {
    'flussbarsch': 5, 'rotauge': 5, 'hecht': 4, 'karpfen': 4, 'rotfeder': 4,
    'brachse': 4, 'schleie': 3, 'reinanke': 3, 'zander': 3, 'aalrutte': 2,
    'wels': 2,
  },
  GewaesserTyp.teich: {
    'karpfen': 5, 'rotauge': 5, 'schleie': 4, 'rotfeder': 4,
    'flussbarsch': 4, 'giebel': 3, 'hecht': 3, 'karausche': 2,
    'graskarpfen': 2, 'zander': 2, 'wels': 1,
  },
  GewaesserTyp.moor: {
    'hecht': 3, 'flussbarsch': 3, 'rotfeder': 3, 'karausche': 3,
    'schleie': 3, 'schlammpeitzger': 1,
  },
};

/// Häufigkeit (0–5) einer Art im Bundesland. Ohne Land: aus der
/// allgemeinen Seltenheit in `groessen.dart`.
int imLand(String fischId, Bundesland? land) {
  if (land == null) return 6 - (fischGroessen[fischId]?.$3 ?? 3);
  final s = landHaeufigkeit[fischId];
  if (s == null) return 2;
  if (land.index < s.length) return int.parse(s[land.index]);
  return int.parse(ausland[fischId]?[land.index - s.length] ?? '${6 - (fischGroessen[fischId]?.$3 ?? 3)}');
}

/// Häufigkeiten (1–5) aller Arten, die im Gewässer zu erwarten sind.
Map<String, int> artenImGewaesser({
  required Bundesland? land,
  GewaesserTyp? typ,
  String name = '',
  List<String> fischarten = const [],
}) {
  final schluessel = name.trim().toLowerCase();
  final fach = gewaesserHaeufigkeit[schluessel];
  final m = <String, int>{};
  if (fach != null || fischarten.isNotEmpty) {
    for (final id in {...?fach?.keys, ...fischarten}) {
      final l = imLand(id, land);
      // Fachquelle zählt, ein Vorkommen im Gewässer heißt mindestens 1.
      m[id] = max(1, fach?[id] ?? l);
    }
  }
  if (m.isEmpty && typ != null) {
    for (final e in typHaeufigkeit[typ]!.entries) {
      final l = imLand(e.key, land);
      if (l > 0) m[e.key] = min(e.value, l + 1);
    }
  }
  if (m.isEmpty) {
    // Gewässer unbekannt: alle Arten des Bundeslands.
    for (final id in landHaeufigkeit.keys) {
      final l = imLand(id, land);
      if (l > 0) m[id] = l;
    }
  }
  return m;
}

/// Gewicht einer Häufigkeitsstufe: jede Stufe doppelt so viele Fische.
double _gewicht(int stufe) => stufe <= 0 ? 0.05 : pow(2, stufe - 1).toDouble();

/// Geschätzter Anteil (0–1) der Art an allen Fischen im Gewässer, ohne
/// Community-Daten. Arten, die dort nicht erwartet werden, bekommen einen
/// kleinen Anteil (selten, aber möglich – z. B. Besatz).
double anteilGeschaetzt(String fischId, Map<String, int> arten, Bundesland? land) {
  final summe = arten.values.fold(0.0, (a, s) => a + _gewicht(s));
  final w = arten.containsKey(fischId)
      ? _gewicht(arten[fischId]!)
      : _gewicht(imLand(fischId, land) > 0 ? 1 : 0) * 0.5;
  final gesamt = arten.containsKey(fischId) ? summe : summe + w;
  return gesamt <= 0 ? 0.05 : w / gesamt;
}

/// Wie stark echte Fänge die Schätzung verschieben: Ab etwa 25 Fängen an
/// einem Gewässer zählt die Community gleich viel wie die Fachquelle.
int get communityGewicht => zahl('communityGewicht');

/// Anteil mit Community-Fängen ([nArt] dieser Art von [nGesamt] Fängen am
/// Gewässer) – Bayes-Mischung mit der Schätzung.
double anteilGemischt(double geschaetzt, int nArt, int nGesamt) =>
    (nArt + communityGewicht * geschaetzt) / (nGesamt + communityGewicht);

/// Seltenheits-Faktor: Anteil im Vergleich zur durchschnittlichen Art im
/// Gewässer ([artenZahl] Arten). Durchschnitt = 1, Spanne 0,6 – 2,5.
double seltenheitsFaktor(double anteil, int artenZahl) {
  final relativ = anteil * max(artenZahl, 1);
  if (relativ <= 0) return 2.5;
  return pow(relativ, -0.4).toDouble().clamp(0.6, 2.5);
}

/// Ob eine Art im Bundesland überhaupt vorkommt (sonst: Prüfung auffällig).
bool kommtVor(String fischId, Bundesland? land) => imLand(fischId, land) > 0;

/// Häufigkeit in den Nachbarregionen: Bayern, Südtirol, Trentino.
/// Fehlt eine Art, gilt die allgemeine Seltenheit (`groessen.dart`).
const ausland = <String, String>{
  'bachforelle': '444', 'regenbogenforelle': '444', 'seeforelle': '211',
  'bachsaibling': '333', 'seesaibling': '211', 'aesche': '322',
  'huchen': '100', 'reinanke': '412', 'hecht': '423', 'zander': '312',
  'flussbarsch': '523', 'wels': '301', 'aalrutte': '312', 'karpfen': '523',
  'schleie': '423', 'brachse': '412', 'barbe': '411', 'nase': '200',
  'aitel': '523', 'rapfen': '200', 'rotauge': '523', 'rotfeder': '423',
  'laube': '412', 'giebel': '312', 'karausche': '211', 'perlfisch': '100',
  'kaulbarsch': '301', 'aal': '311', 'koppe': '444', 'elritze': '444',
  'schmerle': '422', 'gruendling': '412', 'schwarzmundgrundel': '300',
  'kesslergrundel': '200', 'zingel': '100', 'streber': '100',
  'schraetzer': '100', 'sterlet': '100', 'hasel': '311', 'nerfling': '200',
  'zobel': '100', 'zope': '100', 'guester': '301', 'russnase': '200',
  'frauennerfling': '100', 'donaukaulbarsch': '100', 'bitterling': '201',
  'moderlieschen': '211', 'schneider': '200', 'marmorgrundel': '100',
  'stichling': '211', 'sonnenbarsch': '212', 'graskarpfen': '211',
  'goldfisch': '222', 'seelaube': '000', 'sandfelchen': '100',
  'kleine_maraene': '100', 'namaycush': '000', 'hausen': '000',
  'sternhausen': '000', 'glattdick': '000', 'waxdick': '000',
  'semling': '000', 'hundsfisch': '000', 'wolgazander': '000',
  'marmorierte_forelle': '033',
};
