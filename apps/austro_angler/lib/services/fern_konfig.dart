import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/faq.dart';
import '../data/fragen.dart';
import '../data/koeder.dart';
import '../data/texte.dart';
import '../models/bundesland.dart';
import '../models/fisch.dart';
import '../i18n/sprache.dart';
import 'zahlen.dart';
import 'alle_gewaesser.dart';
import 'gewaesser_korrektur.dart';
export 'gewaesser_korrektur.dart';
import 'saison_events.dart';

/// Funktionen, die erst eingeschaltet werden müssen (Standard: aus) –
/// z. B. weil sie erst am Server eingerichtet werden.
const fernOptIn = {'ki', 'premium'};

/// Alle Schalter (Schlüssel → Name). Reihenfolge = Anzeige im Admin-Panel.
const fernFunktionen = <String, String>{
  'karte': 'Karte (in Gewässern)',
  'tab_karte': 'Tab: Karte',
  'tab_feed': 'Tab: Feed',
  'feed': 'Community-Feed',
  'wettfischen': 'Eigene Wettfischen',
  'punkte': 'Rangliste nach Punkten',
  'koeder_tipp': 'Köder-Tipp des Tages',
  'fangverbot': 'Fangverbot-Alarm',
  'grenzgewaesser': 'Grenzgewässer-Hinweis',
  'glocke': 'Glocke (Neuigkeiten)',
  'flagge': 'Flagge pro Fang',
  'wetter': 'Wetter & Beißzeit',
  'angeltage': 'Angeltage',
  'btn_teilen': 'Knopf: Teilen',
  'btn_kommentare': 'Knopf: Kommentare',
  'btn_petri_heil': 'Knopf: Petri Heil',
  'rampenlicht': 'Bester Fang im Rampenlicht',
  'profilrahmen': 'Profilrahmen, Titel, goldenes Symbol',
  'tab_heute': 'Tab: Heute (Startseite)',
  'darf_ich': 'Darf ich …?',
  'favoriten': 'Gewässer folgen (⭐)',
  'monatsgewinne': 'Monatsgewinne Top 50',
  'urlaub': 'Urlaubsmodus',
  'cm_tab': 'Rangliste: cm pro Art',
  'premium': 'Premium-Abo',
  'premium_abzeichen': 'Premium-Abzeichen ⭐ öffentlich',
  'saison_events': 'Saison-Events mit Abzeichen',
  'zielfisch': 'Zielfisch',
  'karriere': 'Angel-Karriere',
  'beissindex': 'Beißindex',
  'ausland': 'Bayern, Südtirol, Trentino',
  'gewicht_schaetzen': 'Gewicht aus Länge schätzen',
  'was_ist_neu': 'Was-ist-neu-Seite',
  'live_angeln': 'Live-Angeln',
  'tageslimit': 'Live-Angeln: Tageslimit',
  'regeln': 'Regeln heute',
  'fischerkarte': 'Digitale Fischerkarte',
  'lizenz_erinnerung': 'Lizenzen mit Erinnerung',
  'album': 'Arten-Sammelalbum',
  'fang_link': 'Fang-Link teilen',
  'csv': 'CSV-Export',
  'statistik_auswertung': 'Statistik-Auswertung',
  'karriere_teilen': 'Karriere als Bild teilen',
  'neue_sprachen': '6 neue Sprachen (pt, da, sv, uk, bg, sr)',
  'vereins_fangliste': 'Fangliste für Vereine',
  'gewaesser_tipps': 'Gewässer-Tipps von Nutzern',
  'mehr_laender': 'Mehr Urlaubsländer (SI, CZ, HR)',
  'ortsnamen': 'Ortsnamen DE/IT umschaltbar',
  'wrapped': 'Angel-Wrapped',
  'ki': 'Austro AI (Chat + Foto)',
  'ki_gewaesser': 'Knopf: Austro AI zu Gewässer fragen',
  'ki_formular': 'KI-Artenerkennung im Fang-Formular',
  'planer': 'Angelplaner (7 Tage)',
  'widget': 'Widget am Startbildschirm',
  'laenge_foto': 'Länge per Foto',
  'vereins_konto': 'Vereins-Konto',
  'offline': 'Offline-Modus',
  'pegel': 'Pegel- und Temperatur-Alarm',
  'tageskarte': 'Tageskarte kaufen',
  'wiegeliste': 'Wettfischen: Live-Wiegeliste',
  'umwelt': 'Umwelt-Meldungen',
  'pruefungstrainer': 'Prüfungstrainer alle Bundesländer',
  'kinder': 'Kinder-Modus',
  'revier_regeln': 'Schonzeiten je Gewässer/Revier',
  'foto_erkennen': 'Fisch per Foto erkennen (am Gewässer)',
  'gewaesser_seite': 'Gewässerseite: Fänge, Parkplatz, Zustieg',
  'live_pegel': 'Live-Pegel und Wassertemperatur',
};

/// Ab welcher Version eine Funktion für alle sichtbar ist (aus dem
/// Sortierspiel, siehe docs/versionen.md). Funktionen bis [appVersion] sind
/// an; spätere aus, außer der Admin gibt sie aus der Ferne frei oder schaltet
/// sie einzeln ein. Fehlt der Eintrag: immer an.
const fernFunktionVersion = <String, String>{
  'karte': '1.0',
  'tab_karte': '1.0',
  'tab_feed': '1.0',
  'feed': '1.0',
  'wettfischen': '1.0',
  'punkte': '1.0',
  'koeder_tipp': '1.0',
  'fangverbot': '1.0',
  'grenzgewaesser': '1.0',
  'glocke': '1.0',
  'flagge': '1.0',
  'wetter': '1.0',
  'angeltage': '1.0',
  'btn_teilen': '1.0',
  'btn_kommentare': '1.0',
  'btn_petri_heil': '1.0',
  'rampenlicht': '1.0',
  'profilrahmen': '1.1',
  'tab_heute': '1.1',
  'darf_ich': '1.1',
  'favoriten': '1.1',
  'monatsgewinne': '1.1',
  'urlaub': '1.1',
  'cm_tab': '1.1',
  'premium': '1.0',
  'premium_abzeichen': '1.0',
  'saison_events': '1.1',
  'zielfisch': '1.2',
  'karriere': '1.2',
  'beissindex': '1.2',
  'ausland': '1.2',
  'gewicht_schaetzen': '1.2',
  'was_ist_neu': '1.2',
  'live_angeln': '1.3',
  'tageslimit': '1.3',
  'regeln': '1.3',
  'fischerkarte': '1.3',
  'lizenz_erinnerung': '1.3',
  'album': '1.3',
  'fang_link': '1.3',
  'csv': '1.3',
  'statistik_auswertung': '1.3',
  'karriere_teilen': '1.3',
  'neue_sprachen': '1.3',
  'vereins_fangliste': '1.3',
  'gewaesser_tipps': '1.3',
  'mehr_laender': '1.3',
  'ortsnamen': '1.3',
  'wrapped': '1.3',
  'ki': '1.4',
  'ki_gewaesser': '1.4',
  'ki_formular': '1.4',
  'planer': '1.4',
  'widget': '1.4',
  'laenge_foto': '1.4',
  'vereins_konto': '1.5',
  'offline': '1.5',
  'pegel': '1.5',
  'tageskarte': '1.5',
  'wiegeliste': '1.5',
  'umwelt': '1.5',
  'pruefungstrainer': '1.6',
  'kinder': '1.6',
  'revier_regeln': '1.7',
  'foto_erkennen': '1.7',
  'gewaesser_seite': '1.7',
  'live_pegel': '1.7',
};

/// Version dieses App-Builds. Bei jedem Release mit pubspec.yaml erhöhen –
/// alle Funktionen bis zu dieser Version sind dann an (Google-Play-Update).
const appVersion = '1.0';

/// Update-Namen.
const versionNamen = <String, String>{
  '1.1': 'Gewinner-Update',
  '1.2': 'Grenzenlos',
  '1.3': 'Datei-Update',
  '1.4': 'Petri-Update',
  '1.5': 'Gemeinschafts-Update',
  '1.6': 'Nachwuchs-Update',
  '1.7': 'Revier-Update',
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
///   gewaesser: {'inn-braunau': {lat: 48.26, lon: 13.04, hinweis: '…',
///       text: '…', fische: ['hecht'], preise: {'Tageskarte': 20},
///       kauf: '…', url: '…', stand: '2027', gruen: true}},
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
    this.eventsFern,
    this.roh = const {},
  });

  /// Saison-Events aus der Fern-Konfig; `null` = Feld fehlt.
  final List<SaisonEvent>? eventsFern;

  /// Saison-Events (siehe [SaisonEvent]). Hat die Fern-Konfig kein Feld
  /// `events`, gelten die eingebauten [standardEvents] des aktuellen Jahres.
  List<SaisonEvent> get events =>
      eventsFern ?? standardEvents(DateTime.now());

  /// Kommen die Events aus [standardEvents] (nicht aus der Fern-Konfig)?
  bool get eventsStandard => eventsFern == null;

  /// Das ganze Dokument – für Bausteine mit eigenen Feldern (z. B.
  /// `pegelQuelle`, `tageskarten`, `umweltKontakte`, `offlineKacheln`),
  /// die ihre Werte selbst prüfen.
  final Map<String, dynamic> roh;

  /// Aus der Ferne vorgezogene Freigabe (z. B. „1.2“); `null` = nur [appVersion].
  final String? freigabe;

  /// Aus der Ferne geänderte Zuordnung Funktion → Version.
  final Map<String, String> versionen;


  String? versionVon(String funktion) =>
      versionen[funktion] ?? fernFunktionVersion[funktion];

  /// Ist die Version der Funktion schon freigegeben?
  bool freigegeben(String funktion) {
    final v = versionVon(funktion);
    if (v == null) return true;
    return versionVergleich(v, freigegebenBis) <= 0;
  }

  /// Höhere von App-Version und Fern-Freigabe.
  String get freigegebenBis {
    final f = freigabe;
    return f != null && versionVergleich(f, appVersion) > 0 ? f : appVersion;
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
        final k = GewaesserKorrektur.aus(v);
        if (k != null) gewaesser[e.key as String] = k;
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
      eventsFern:
          d.containsKey('events') ? SaisonEvent.liste(d['events']) : null,
      freigabe: d['freigabe'] is String ? d['freigabe'] as String : null,
      roh: d,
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

  /// Regeln je Fisch, z. B. `{'hecht': {von: '1.2.', bis: '31.5.', mass: 60}}`.
  static Map<String, Regel> regelnJeFisch(Object? j) => {
        if (j is Map)
          for (final e in j.entries)
            if (e.key is String && e.value is Map)
              e.key as String: ?_regel(e.value as Map),
      };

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
    textAenderungen
      ..clear()
      ..addAll(FernDaten._texte(neu.roh['bildtexte']));
    textStand.value++;
    zahlenAenderungen
      ..clear()
      ..addAll({
        if (neu.roh['zahlen'] case final Map z)
          for (final e in z.entries)
            if (e.key is String && e.value is num)
              e.key as String: (e.value as num).toInt(),
      });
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

  /// Die ganze Konfiguration (für den Experten-Editor).
  Map<String, dynamic> get rohdaten => daten.roh;

  /// Ersetzt die ganze Konfiguration.
  Future<void> allesSetzen(Map<String, dynamic> neu) => _doc.set(neu);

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
    // Ohne Abo keine Fragen zu Premium und Preisen zeigen.
    if (t.key == '⭐ Premium' && !funktionAn('premium')) continue;
    for (final f in t.value) {
      // Die Challenge gibt es erst mit den Monatsgewinnen.
      if (f.frage == 'Was ist die Monats-Challenge?' &&
          !funktionAn('monatsgewinne')) {
        continue;
      }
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
/// „ausland“ freigegeben ist, Slowenien, Tschechien, Kroatien mit
/// „mehr_laender“. Das gewählte Land bleibt immer dabei.
List<Bundesland> sichtbareLaender([Bundesland? gewaehlt]) => [
      for (final b in Bundesland.values)
        if (b.oesterreich ||
            b == gewaehlt ||
            (b.urlaubsland ? funktionAn('mehr_laender') : funktionAn('ausland')))
          b,
    ];
