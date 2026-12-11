import '../i18n/sprache.dart';
import 'bundesland.dart';
import '../data/regeln_ausland.dart';

/// Ein Tag im Jahr (ohne Jahreszahl), z. B. 16.9.
class Tag {
  const Tag(this.tag, this.monat);

  final int tag;
  final int monat;

  int get _wert => monat * 100 + tag;

  /// Nächstes Datum ab [ab] (heute zählt mit).
  DateTime naechstes(DateTime ab) {
    final heute = DateTime(ab.year, ab.month, ab.day);
    final d = imJahr(ab.year);
    return d.isBefore(heute) ? imJahr(ab.year + 1) : d;
  }

  /// Datum in [jahr]; der 29.2. wird in Nicht-Schaltjahren zum 28.2.
  DateTime imJahr(int jahr) {
    final letzter = DateTime(jahr, monat + 1, 0).day;
    return DateTime(jahr, monat, tag > letzter ? letzter : tag);
  }

  @override
  String toString() => '$tag.$monat.';
}

/// Schonzeit und Brittelmaß einer Fischart in einem Bundesland.
class Regel {
  const Regel({
    this.von,
    this.bis,
    this.mindestmassCm,
    this.ganzjaehrigGeschont = false,
    this.unbekannt = false,
    this.hinweis,
  });

  /// Keine Daten vorhanden: in der App als "bitte prüfen" angezeigt.
  const Regel.unbekannt() : this(unbekannt: true);

  const Regel.ganzjaehrig() : this(ganzjaehrigGeschont: true);

  final Tag? von;
  final Tag? bis;
  final int? mindestmassCm;
  final bool ganzjaehrigGeschont;
  final bool unbekannt;
  final String? hinweis;

  String get schonzeitText {
    if (unbekannt) return 'unbekannt – bitte prüfen';
    if (ganzjaehrigGeschont) return 'ganzjährig geschont';
    if (von == null || bis == null) return 'keine';
    return '$von – $bis';
  }

  String get mindestmassText {
    if (unbekannt) return 'unbekannt – bitte prüfen';
    if (ganzjaehrigGeschont) return '–';
    if (mindestmassCm == null) return 'keines';
    return '$mindestmassCm cm';
  }

  /// Tage bis zum Ende der Schonzeit (wenn gerade geschont), sonst null.
  int? tageBisOffen(DateTime heute) {
    if (istGeschont(heute) != true || ganzjaehrigGeschont) return null;
    return _tageZwischen(heute, bis!.naechstes(heute)) + 1;
  }

  /// Tage bis zum Beginn der Schonzeit (wenn gerade offen), sonst null.
  int? tageBisSchonzeit(DateTime heute) {
    if (istGeschont(heute) != false || von == null) return null;
    return _tageZwischen(heute, von!.naechstes(heute));
  }

  /// Ob [datum] in der Schonzeit liegt. `null`, wenn es keine Daten gibt.
  bool? istGeschont(DateTime datum) {
    if (unbekannt) return null;
    if (ganzjaehrigGeschont) return true;
    if (von == null || bis == null) return false;
    final heute = datum.month * 100 + datum.day;
    if (von!._wert <= bis!._wert) {
      return heute >= von!._wert && heute <= bis!._wert;
    }
    // Schonzeit über den Jahreswechsel, z. B. 16.9. – 15.3.
    return heute >= von!._wert || heute <= bis!._wert;
  }
}

/// Korrekturen aus der Ferne (Fern-Konfig): Fisch-ID → Land → Regel.
/// Gehen den eingebauten Regeln vor, damit ein Fehler ohne App-Update
/// behoben werden kann.
final Map<String, Map<Bundesland, Regel>> regelKorrekturen = {};

/// Text-Korrekturen aus der Ferne (Fern-Konfig): Fisch-ID → Feld → Text.
/// Erlaubte Felder siehe [fischTextFelder].
final Map<String, Map<String, String>> fischKorrekturen = {};

/// Felder eines Fisches, die aus der Ferne korrigiert werden dürfen.
const fischTextFelder = <String, String>{
  'name': 'Name',
  'familie': 'Familie',
  'merkmale': 'Merkmale',
  'lebensraum': 'Lebensraum',
  'koeder': 'Köder',
};

class Fisch {
  const Fisch({
    required this.id,
    required String name,
    required String familie,
    required String merkmale,
    required String lebensraum,
    required String koeder,
    required this.regeln,
    this.raubfisch = false,
    this.geschuetzt = false,
    this.eingeschleppt = false,
    this.ausgestorben = false,
  })  : _name = name, // ignore: prefer_initializing_formals
        _familie = familie, // ignore: prefer_initializing_formals
        _merkmale = merkmale, // ignore: prefer_initializing_formals
        _lebensraum = lebensraum, // ignore: prefer_initializing_formals
        _koeder = koeder; // ignore: prefer_initializing_formals

  final String id;
  final String _name;
  final String _familie;
  final String _merkmale;
  final String _lebensraum;
  final String _koeder;

  /// Fern-Korrektur vor eingebautem Text, danach übersetzt (siehe `tr`).
  String _text(String feld, String standard) =>
      tr(fischKorrekturen[id]?[feld] ?? standard);

  String get name => _text('name', _name);
  String get familie => _text('familie', _familie);
  String get merkmale => _text('merkmale', _merkmale);
  String get lebensraum => _text('lebensraum', _lebensraum);
  String get koeder => _text('koeder', _koeder);

  /// Eingebauter Text eines Feldes (ohne Fern-Korrektur) – für den Admin.
  String standardText(String feld) => switch (feld) {
        'name' => _name,
        'familie' => _familie,
        'merkmale' => _merkmale,
        'lebensraum' => _lebensraum,
        _ => _koeder,
      };

  final bool raubfisch;

  /// FFH-Art, darf nicht entnommen werden.
  final bool geschuetzt;

  /// Nicht heimisch (eingesetzt oder eingeschleppt).
  final bool eingeschleppt;

  /// In Österreich ausgestorben oder verschollen.
  final bool ausgestorben;
  final Map<Bundesland, Regel> regeln;

  Regel regel(Bundesland land) =>
      regelKorrekturen[id]?[land] ??
      regeln[land] ??
      regelnAusland[id]?[land] ??
      const Regel.unbekannt();
}

/// Ganze Kalendertage von [a] bis [b] – in UTC gerechnet, sonst fehlt über
/// die Sommerzeit-Umstellung eine Stunde und es wird ein Tag zu wenig.
int _tageZwischen(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;
