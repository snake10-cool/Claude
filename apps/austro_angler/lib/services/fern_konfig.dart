import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../data/faq.dart';
import '../data/fragen.dart';
import '../data/koeder.dart';
import '../data/texte.dart';
import '../models/bundesland.dart';
import '../models/fisch.dart';
import 'alle_gewaesser.dart';

/// Funktionen, die erst eingeschaltet werden müssen (Standard: aus) –
/// z. B. weil sie erst am Server eingerichtet werden.
const fernOptIn = {'ki'};

/// Funktionen, die der Admin aus der Ferne abschalten kann (Schlüssel → Name).
const fernFunktionen = <String, String>{
  'darf_ich': 'Darf ich …?',
  'zielfisch': 'Zielfisch',
  'ki': 'Petri-KI (Chat + Foto-Erkennung)',
  'karriere': 'Angel-Karriere',
  'planer': 'Angelplaner (7 Tage)',
  'live_angeln': 'Live-Angeln',
  'regeln': 'Regeln heute',
  'fischerkarte': 'Fischerkarte',
  'wetter': 'Wetter & Beißzeit',
  'beissindex': 'Beißindex (statt Wetter-Karte)',
  'karte': 'Karte',
  'feed': 'Community-Feed',
  'angeltage': 'Angeltage',
  'wettfischen': 'Eigene Wettfischen',
  'album': 'Arten-Sammelalbum',
  'fang_link': 'Fang-Link teilen',
  'csv': 'CSV-Export',
  'punkte': 'Rangliste nach Punkten + cm pro Art',
  'monatsgewinne': 'Monatsgewinne Top 50',
  'urlaub': 'Urlaubsmodus',
  'koeder_tipp': 'Köder-Tipp des Tages',
  'fangverbot': 'Fangverbot-Alarm',
  'ausland': 'Bayern, Südtirol, Trentino',
  'grenzgewaesser': 'Grenzgewässer-Hinweis',
  'neue_sprachen': '6 neue Sprachen (pt, da, sv, uk, bg, sr)',
};

/// Ab welcher App-Version eine Funktion für alle sichtbar ist. Bis der Admin
/// diese Version freigibt (`freigabe` in `konfig/app`), ist sie aus –
/// außer er schaltet sie einzeln ein. Fehlt der Eintrag: immer freigegeben.
/// Die Zuordnung kommt aus dem Sortierspiel und lässt sich aus der Ferne
/// über `versionen: {punkte: '1.5'}` ändern.
const fernFunktionVersion = <String, String>{
  // Zuordnung aus dem Sortierspiel (13.12.2026).
  'karte': '1.0',
  'wettfischen': '1.0',
  'punkte': '1.0',
  'monatsgewinne': '1.1',
  'koeder_tipp': '1.0',
  'fangverbot': '1.0',
  'grenzgewaesser': '1.0',
  'darf_ich': '1.1',
  'urlaub': '1.1',
  'zielfisch': '1.2',
  'karriere': '1.2',
  'beissindex': '1.2',
  'ausland': '1.2',
  'live_angeln': '1.3',
  'regeln': '1.3',
  'fischerkarte': '1.3',
  'album': '1.3',
  'fang_link': '1.3',
  'csv': '1.3',
  'neue_sprachen': '1.3',
  'ki': '1.4',
  'planer': '1.4',
};

/// Vergleicht Versionen wie „1.10“ > „1.9“.
int versionVergleich(String a, String b) {
  final x = a.split('.'), y = b.split('.');
  for (var i = 0; i < x.length || i < y.length; i++) {
    final m = i < x.length ? int.tryParse(x[i]) ?? 0 : 0;
    final n = i < y.length ? int.tryParse(y[i]) ?? 0 : 0;
    if (m != n) return m.compareTo(n);
  }
  return 0;
}

typedef FernBanner = ({String id, String text, bool warnung});
typedef GewaesserKorrektur = ({LatLng? position, String? hinweis});

/// FAQ-Eintrag aus der Ferne. [ersetzt] = Frage eines eingebauten Eintrags,
/// der ersetzt (oder mit [aus] ausgeblendet) wird; sonst kommt er dazu.
typedef FernFaq = ({
  String thema,
  String frage,
  String antwort,
  String? ersetzt,
  bool aus,
});

/// Quizfrage aus der Ferne. [ersetzt] = Text einer eingebauten Frage.
/// Die erste Antwort ist die richtige (wie bei den eingebauten Fragen).
typedef FernFrage = ({Frage? frage, String? ersetzt, bool aus});

/// Inhalt von `konfig/app` in Firestore, z. B.
/// ```
/// { aus: ['darf_ich'],
///   banner: {id: '2026-10-14', text: 'Wetter gestört', art: 'warnung'},
///   gewaesser: {'inn-braunau': {lat: 48.26, lon: 13.04, hinweis: '…'}},
///   schonzeiten: {'hecht': {'Oberösterreich': {von: '1.2.', bis: '31.3.',
///                                              mass: 50, ganzjaehrig: false}}},
///   texte: {'premium.hinweis': '…'},
///   fische: {'hecht': {merkmale: '…', koeder: '…'}},
///   faq: [{thema: '🎣 Allgemein', frage: '…', antwort: '…',
///          ersetzt: 'alte Frage (optional)', aus: false}],
///   quiz: [{thema: 'Fischkunde', text: '…', antworten: ['richtig', '…'],
///           erklaerung: '…', ersetzt: 'alter Fragetext (optional)'}],
///   koeder: {'hecht': ['Frühling', 'Sommer', 'Herbst', 'Winter']} }
/// ```
class FernDaten {
  FernDaten({
    this.aus = const {},
    this.ein = const {},
    this.banner,
    this.gewaesser = const {},
    this.schonzeiten = const {},
    this.texte = const {},
    this.fische = const {},
    this.faq = const [],
    this.quiz = const [],
    this.koeder = const {},
    this.freigabe,
    this.versionen = const {},
  });

  /// Höchste freigegebene Version (z. B. „1.1“); `null` = nur 1.0.
  final String? freigabe;

  /// Aus der Ferne geänderte Zuordnung Funktion → Version.
  final Map<String, String> versionen;

  String? versionVon(String funktion) =>
      versionen[funktion] ?? fernFunktionVersion[funktion];

  /// Ist die Version der Funktion schon freigegeben?
  bool freigegeben(String funktion) {
    final v = versionVon(funktion);
    if (v == null) return true;
    return versionVergleich(v, freigabe ?? '1.0') <= 0;
  }

  final Set<String> aus;

  /// Eingeschaltete Opt-in-Funktionen (siehe [fernOptIn]).
  final Set<String> ein;
  final FernBanner? banner;
  final Map<String, GewaesserKorrektur> gewaesser;
  final Map<String, Map<Bundesland, Regel>> schonzeiten;

  /// Überschriebene Bildschirmtexte (Schlüssel siehe [fernTexteStandard]).
  final Map<String, String> texte;

  /// Text-Korrekturen je Fisch-ID (Felder siehe [fischTextFelder]).
  final Map<String, Map<String, String>> fische;
  final List<FernFaq> faq;
  final List<FernFrage> quiz;

  /// Köder-Tipps je Fisch-ID: genau 4 Texte (Frühling … Winter).
  final Map<String, List<String>> koeder;

  /// Liest das Dokument. Unbrauchbare Einträge werden übersprungen, damit ein
  /// Tippfehler in der Konsole nie die App stört.
  factory FernDaten.aus(Map<String, dynamic>? d) {
    if (d == null) return FernDaten();
    final aus = <String>{
      for (final a in (d['aus'] as List?) ?? const [])
        if (a is String) a,
    };
    final ein = <String>{
      for (final a in (d['an'] as List?) ?? const [])
        if (a is String) a,
    };

    FernBanner? banner;
    final b = d['banner'];
    if (b is Map && b['text'] is String && (b['text'] as String).trim().isNotEmpty) {
      final text = (b['text'] as String).trim();
      banner = (
        id: b['id'] is String ? b['id'] as String : text,
        text: text,
        warnung: b['art'] == 'warnung',
      );
    }

    final gewaesser = <String, GewaesserKorrektur>{};
    final g = d['gewaesser'];
    if (g is Map) {
      for (final e in g.entries) {
        final v = e.value;
        if (e.key is! String || v is! Map) continue;
        final lat = v['lat'], lon = v['lon'];
        final pos = lat is num && lon is num && lat.abs() <= 90 && lon.abs() <= 180
            ? LatLng(lat.toDouble(), lon.toDouble())
            : null;
        final hinweis = v['hinweis'] is String ? v['hinweis'] as String : null;
        if (pos != null || hinweis != null) {
          gewaesser[e.key as String] = (position: pos, hinweis: hinweis);
        }
      }
    }

    final schonzeiten = <String, Map<Bundesland, Regel>>{};
    final s = d['schonzeiten'];
    if (s is Map) {
      for (final f in s.entries) {
        if (f.key is! String || f.value is! Map) continue;
        final regeln = <Bundesland, Regel>{};
        for (final l in (f.value as Map).entries) {
          final land = Bundesland.ausName(l.key as String?);
          final r = l.value;
          if (land == null || r is! Map) continue;
          final regel = _regel(r);
          if (regel != null) regeln[land] = regel;
        }
        if (regeln.isNotEmpty) schonzeiten[f.key as String] = regeln;
      }
    }
    return FernDaten(
      aus: aus,
      ein: ein,
      banner: banner,
      gewaesser: gewaesser,
      schonzeiten: schonzeiten,
      texte: _texte(d['texte']),
      fische: _fische(d['fische']),
      faq: _faq(d['faq']),
      quiz: _quiz(d['quiz']),
      koeder: _koeder(d['koeder']),
      freigabe: d['freigabe'] is String ? d['freigabe'] as String : null,
      versionen: {
        if (d['versionen'] is Map)
          for (final e in (d['versionen'] as Map).entries)
            if (e.key is String && e.value is String)
              e.key as String: e.value as String,
      },
    );
  }

  /// Nicht-leerer, getrimmter Text – sonst null.
  static String? _str(Object? v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  static Map<String, String> _texte(Object? t) => {
        if (t is Map)
          for (final e in t.entries)
            // Leerer Text ist erlaubt (z. B. Hinweis ausblenden).
            if (e.key is String && e.value is String)
              e.key as String: (e.value as String).trim(),
      };

  static Map<String, Map<String, String>> _fische(Object? f) {
    final ergebnis = <String, Map<String, String>>{};
    if (f is! Map) return ergebnis;
    for (final e in f.entries) {
      if (e.key is! String || e.value is! Map) continue;
      final felder = <String, String>{
        for (final x in (e.value as Map).entries)
          if (fischTextFelder.containsKey(x.key) && _str(x.value) != null)
            x.key as String: _str(x.value)!,
      };
      if (felder.isNotEmpty) ergebnis[e.key as String] = felder;
    }
    return ergebnis;
  }

  static List<FernFaq> _faq(Object? f) => [
        if (f is List)
          for (final e in f)
            if (e is Map) ?_faqEintrag(e),
      ];

  static FernFaq? _faqEintrag(Map e) {
    final aus = e['aus'] == true;
    final ersetzt = _str(e['ersetzt']);
    final thema = _str(e['thema']) ?? '';
    final frage = _str(e['frage']) ?? '';
    final antwort = _str(e['antwort']) ?? '';
    // Ausblenden braucht nur die alte Frage, alles andere Frage + Antwort.
    if (aus ? ersetzt == null : frage.isEmpty || antwort.isEmpty) return null;
    return (
      thema: thema,
      frage: frage,
      antwort: antwort,
      ersetzt: ersetzt,
      aus: aus,
    );
  }

  static List<FernFrage> _quiz(Object? q) => [
        if (q is List)
          for (final e in q)
            if (e is Map) ?_quizEintrag(e),
      ];

  static FernFrage? _quizEintrag(Map e) {
    final aus = e['aus'] == true;
    final ersetzt = _str(e['ersetzt']);
    if (aus) return ersetzt == null ? null : (frage: null, ersetzt: ersetzt, aus: true);
    final text = _str(e['text']);
    final antworten = <String>[
      for (final a in (e['antworten'] is List ? e['antworten'] as List : const []))
        ?_str(a),
    ];
    // Wie die eingebauten Fragen: genau 4 verschiedene Antworten.
    if (text == null || antworten.length != 4 || antworten.toSet().length != 4) {
      return null;
    }
    return (
      frage: Frage(_str(e['thema']) ?? 'Allgemein', text, antworten,
          _str(e['erklaerung']) ?? ''),
      ersetzt: ersetzt,
      aus: false,
    );
  }

  static Map<String, List<String>> _koeder(Object? k) {
    final ergebnis = <String, List<String>>{};
    if (k is! Map) return ergebnis;
    for (final e in k.entries) {
      final v = e.value;
      if (e.key is! String || v is! List) continue;
      final tipps = [for (final t in v) _str(t)];
      // Genau 4 Jahreszeiten, keine leer – sonst lieber der Standard.
      if (tipps.length == 4 && !tipps.contains(null)) {
        ergebnis[e.key as String] = tipps.cast<String>();
      }
    }
    return ergebnis;
  }

  static Regel? _regel(Map r) {
    final mass = r['mass'] is num ? (r['mass'] as num).toInt() : null;
    final hinweis = r['hinweis'] is String ? r['hinweis'] as String : null;
    if (r['ganzjaehrig'] == true) {
      return Regel(ganzjaehrigGeschont: true, hinweis: hinweis);
    }
    final von = _tag(r['von']), bis = _tag(r['bis']);
    if ((von == null) != (bis == null)) return null; // nur eins von beiden
    return Regel(von: von, bis: bis, mindestmassCm: mass, hinweis: hinweis);
  }

  /// "1.2." oder "1.2" → Tag(1, 2).
  static Tag? _tag(Object? t) {
    if (t is! String) return null;
    final m = RegExp(r'^\s*(\d{1,2})\.(\d{1,2})\.?\s*$').firstMatch(t);
    if (m == null) return null;
    final tag = int.parse(m[1]!), monat = int.parse(m[2]!);
    if (monat < 1 || monat > 12 || tag < 1 || tag > 31) return null;
    return Tag(tag, monat);
  }
}

/// Hält die Fern-Einstellungen aktuell (Firestore merkt sich den letzten
/// Stand auch offline) und wendet Daten-Korrekturen sofort an.
class FernKonfig extends ChangeNotifier {
  FernKonfig._();

  static final instanz = FernKonfig._();

  FernDaten daten = FernDaten();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _abo;

  DocumentReference<Map<String, dynamic>> get _doc =>
      FirebaseFirestore.instance.doc('konfig/app');

  void starten() {
    _abo ??= _doc.snapshots().listen(
          (s) => uebernehmen(FernDaten.aus(s.data())),
          onError: (Object e) => debugPrint('Fern-Konfig: $e'),
        );
  }

  void uebernehmen(FernDaten neu) {
    daten = neu;
    regelKorrekturen
      ..clear()
      ..addAll(neu.schonzeiten);
    fischKorrekturen
      ..clear()
      ..addAll(neu.fische);
    alleGewaesser.korrekturenSetzen(neu.gewaesser);
    notifyListeners();
  }

  bool an(String funktion) {
    if (daten.aus.contains(funktion)) return false;
    if (daten.ein.contains(funktion)) return true;
    if (fernOptIn.contains(funktion)) return false;
    return daten.freigegeben(funktion);
  }

  // ── Nur Admin (siehe Regeln) ──

  /// Schaltet eine Funktion ausdrücklich ein oder aus (gilt vor der Version).
  Future<void> funktionSetzen(String funktion, {required bool an}) => _doc.set({
        'an': an
            ? FieldValue.arrayUnion([funktion])
            : FieldValue.arrayRemove([funktion]),
        'aus': an
            ? FieldValue.arrayRemove([funktion])
            : FieldValue.arrayUnion([funktion]),
      }, SetOptions(merge: true));

  /// Schalter zurück auf „nach Version“.
  Future<void> funktionNachVersion(String funktion) => _doc.set({
        'an': FieldValue.arrayRemove([funktion]),
        'aus': FieldValue.arrayRemove([funktion]),
      }, SetOptions(merge: true));

  /// Gibt alle Funktionen bis einschließlich [version] frei.
  Future<void> freigabeSetzen(String version) =>
      _doc.set({'freigabe': version}, SetOptions(merge: true));

  /// Ordnet eine Funktion einer anderen Version zu.
  Future<void> versionSetzen(String funktion, String version) => _doc.set({
        'versionen': {funktion: version},
      }, SetOptions(merge: true));

  Future<void> bannerSetzen(String text, {required bool warnung}) =>
      _doc.set({
        'banner': text.trim().isEmpty
            ? FieldValue.delete()
            : {
                'id': DateTime.now().millisecondsSinceEpoch.toString(),
                'text': text.trim(),
                'art': warnung ? 'warnung' : 'info',
              },
      }, SetOptions(merge: true));

  /// Setzt einen Wert im Dokument; `null` löscht ihn (Standard gilt wieder).
  Future<void> wertSetzen(String feld, Object? wert) => _doc.set(
        {feld: wert ?? FieldValue.delete()},
        SetOptions(merge: true),
      );

  /// Setzt einen Eintrag in einer Map, z. B. `texte.premium.hinweis`.
  /// `null` löscht ihn. Schlüssel mit Punkten gehen über [FieldPath].
  Future<void> eintragSetzen(
      String feld, String schluessel, Object? wert) async {
    try {
      await _doc.update({
        FieldPath([feld, schluessel]): wert ?? FieldValue.delete(),
      });
    } on FirebaseException catch (e) {
      // Dokument gibt es noch nicht: neu anlegen.
      if (e.code != 'not-found' || wert == null) rethrow;
      await _doc.set({
        feld: {schluessel: wert},
      }, SetOptions(merge: true));
    }
  }
}

final fernKonfig = FernKonfig.instanz;

/// Bildschirmtext: Fern-Wert, sonst Standard aus [fernTexteStandard].
String fernText(String schluessel) =>
    fernKonfig.daten.texte[schluessel] ??
    fernTexteStandard[schluessel]?.text ??
    '';

/// FAQ mit Fern-Korrekturen: Ersetzen, Ausblenden, Ergänzen.
Map<String, List<FaqEintrag>> aktuelleFaq([List<FernFaq>? korrekturen]) {
  final k = korrekturen ?? fernKonfig.daten.faq;
  final ersetzen = {
    for (final e in k)
      if (e.ersetzt != null) e.ersetzt!: e,
  };
  final ergebnis = <String, List<FaqEintrag>>{};
  for (final t in faqStandard.entries) {
    for (final f in t.value) {
      final x = ersetzen.remove(f.frage);
      if (x == null) {
        (ergebnis[t.key] ??= []).add(f);
      } else if (!x.aus) {
        final thema = x.thema.isEmpty ? t.key : x.thema;
        (ergebnis[thema] ??= []).add(FaqEintrag(x.frage, x.antwort));
      }
    }
  }
  // Neue Einträge (und Ersetzungen, deren alte Frage es nicht mehr gibt).
  for (final e in k) {
    if (e.aus || (e.ersetzt != null && !ersetzen.containsKey(e.ersetzt))) {
      continue;
    }
    (ergebnis[e.thema.isEmpty ? '🆕 Neu' : e.thema] ??= [])
        .add(FaqEintrag(e.frage, e.antwort));
  }
  return ergebnis;
}

/// Prüfungsfragen mit Fern-Korrekturen: Ersetzen, Ausblenden, Ergänzen.
/// Mit [land] Bayern kommen die bayerischen Rechtsfragen statt der
/// österreichischen.
List<Frage> aktuelleFragen([List<FernFrage>? korrekturen, Bundesland? land]) {
  final k = korrekturen ?? fernKonfig.daten.quiz;
  final basis = land == Bundesland.bayern
      ? [
          for (final f in pruefungsfragen)
            if (f.thema != 'Recht') f,
          ...pruefungsfragenBayern,
        ]
      : pruefungsfragen;
  final ersetzen = {
    for (final e in k)
      if (e.ersetzt != null) e.ersetzt!: e,
  };
  final ergebnis = <Frage>[];
  for (final f in basis) {
    final x = ersetzen.remove(f.text);
    if (x == null) {
      ergebnis.add(f);
    } else if (!x.aus) {
      ergebnis.add(x.frage!);
    }
  }
  for (final e in k) {
    if (e.aus || (e.ersetzt != null && !ersetzen.containsKey(e.ersetzt))) {
      continue;
    }
    ergebnis.add(e.frage!);
  }
  return ergebnis;
}

/// Köder-Tipps (Frühling … Winter) eines Fisches, Fern-Wert geht vor.
List<String>? koederTippsFuer(String fischId) =>
    fernKonfig.daten.koeder[fischId] ?? koederTipps[fischId];

/// Kurzform für Widgets: ob eine Funktion gerade an ist.
bool funktionAn(String funktion) => fernKonfig.an(funktion);

/// Länder/Regionen zur Auswahl: Bayern, Südtirol, Trentino erst, wenn
/// „ausland“ freigegeben ist. Das gewählte Land bleibt immer dabei.
List<Bundesland> sichtbareLaender([Bundesland? gewaehlt]) => [
      for (final b in Bundesland.values)
        if (b.oesterreich || b == gewaehlt || funktionAn('ausland')) b,
    ];
