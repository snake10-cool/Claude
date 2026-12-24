import 'package:latlong2/latlong.dart';

import 'bundesland.dart';
import '../i18n/sprache.dart';

enum GewaesserTyp {
  fluss('Fluss'),
  bach('Bach'),
  see('See'),
  teich('Teich'),
  kanal('Kanal'),
  moor('Moorgebiet');

  bool get fliesst => this == fluss || this == bach || this == kanal;

  const GewaesserTyp(this.name);

  final String name;
}

/// Wie sicher die Fischarten eines Gewässers sind.
enum FischQuelle {
  geprueft('✅', 'Geprüft (Verein/Lizenz)'),
  bekannt('📚', 'Aus Fachquellen'),
  typisch('❔', 'Nur typisch für den Gewässertyp');

  const FischQuelle(this.zeichen, this.text);

  final String zeichen;
  final String text;

  bool get sicher => this != typisch;
}

class Preis {
  const Preis(this.art, this.euro);

  /// z. B. "Tageskarte", "Wochenkarte".
  final String art;
  final double euro;

  String get euroText =>
      '€ ${euro.toStringAsFixed(euro % 1 == 0 ? 0 : 2).replaceAll('.', ',')}';
}

class Gewaesser {
  const Gewaesser({
    required this.id,
    required this.name,
    required this.typ,
    required this.land,
    required this.ort,
    required this.position,
    required this.beschreibung,
    required this.fischarten,
    required this.preise,
    required this.kartenverkauf,
    required this.quelle,
    required this.stand,
    this.hinweis,
    this.lizenzUrl,
    this.bezirk = '',
    this.gemeinden = const [],
    this.groesse,
    this.ausOsm = false,
    this.geprueft = false,
    this.ortUnbekannt = false,
    this.teilInfo = false,
    this.fischQuelle = FischQuelle.geprueft,
  });

  /// Automatisch aus OpenStreetMap: ohne geprüfte Lizenz- und Preisinfos.
  Gewaesser.osm({
    required this.id,
    required this.name,
    required this.typ,
    required this.land,
    required this.bezirk,
    required this.gemeinden,
    required this.position,
    required double this.groesse,
    required this.stand,
    List<String>? bekannteFische,
  })  : ort = gemeinden.isEmpty ? bezirk : gemeinden.join(', '),
        beschreibung = _osmText(name, typ, bezirk, gemeinden, groesse),
        fischarten = bekannteFische ?? typischeFische[typ] ?? const [],
        fischQuelle =
            bekannteFische != null ? FischQuelle.bekannt : FischQuelle.typisch,
        preise = const [],
        kartenverkauf = 'Die Lizenz vergibt der Fischereiberechtigte – oft '
            'ein Verein, eine Gemeinde oder ein Grundbesitzer. Frag im '
            'Angelgeschäft, beim Gemeindeamt oder beim Landesfischereiverband. '
            'Viele Lizenzen gibt es auch online, z. B. bei hejfish.',
        quelle = 'OpenStreetMap-Mitwirkende (ODbL)',
        hinweis = 'Automatisch aus OpenStreetMap: Lizenz und Preise sind '
            'noch nicht geprüft. Kennst du sie? Tipp unten auf '
            '"Preis ergänzen" oder melde die Infos.',
        lizenzUrl = null,
        geprueft = false,
        teilInfo = false,
        ortUnbekannt = false,
        ausOsm = true;

  static String _osmText(String name, GewaesserTyp typ, String bezirk,
      List<String> gemeinden, double groesse) {
    final wo = gemeinden.isEmpty
        ? trx('im Bezirk {}', [bezirk])
        : gemeinden.length == 1
            ? trx('in {} (Bezirk {})', [gemeinden.first, bezirk])
            : trx('durch {} Gemeinden im Bezirk {}', [gemeinden.length, bezirk]);
    final mass = typ.fliesst
        ? trx('Rund {} km Lauf in diesem Bezirk.', [_zahl(groesse)])
        : trx('Fläche rund {} ha.', [_zahl(groesse)]);
    return '${typ.name} $wo. $mass';
  }

  static String _zahl(double z) =>
      (z >= 10 ? z.toStringAsFixed(0) : z.toStringAsFixed(1))
          .replaceAll('.', ',');

  /// Kopie mit Änderungen aus der Ferne; `null` = Feld bleibt.
  Gewaesser mitKorrektur({
    LatLng? position,
    String? hinweis,
    String? text,
    List<String>? fische,
    List<Preis>? preise,
    String? kauf,
    String? url,
    String? stand,
    bool? gruen,
  }) =>
      Gewaesser(
        id: id,
        name: name,
        typ: typ,
        land: land,
        ort: ort,
        position: position ?? this.position,
        beschreibung: text ?? beschreibung,
        fischarten: fische ?? fischarten,
        preise: preise ?? this.preise,
        kartenverkauf: kauf ?? kartenverkauf,
        quelle: quelle,
        stand: stand ?? this.stand,
        hinweis: hinweis ?? this.hinweis,
        lizenzUrl: url ?? lizenzUrl,
        bezirk: bezirk,
        gemeinden: gemeinden,
        groesse: groesse,
        ausOsm: ausOsm,
        geprueft: gruen ?? geprueft,
        teilInfo: gruen != true && teilInfo,
        ortUnbekannt: position == null && ortUnbekannt,
        fischQuelle: fischQuelle,
      );

  /// Kopie mit geprüften Infos und geprüfter Lage aus
  /// assets/daten/geprueft.json.
  Gewaesser mitPruefung(Map<String, dynamic> p) => Gewaesser(
        id: id,
        name: name,
        typ: typ,
        land: land,
        ort: ort,
        position: LatLng(
            (p['lat'] as num).toDouble(), (p['lon'] as num).toDouble()),
        beschreibung: p['text'] as String? ?? beschreibung,
        fischarten: (p['fische'] as List?)?.cast<String>() ?? fischarten,
        preise: p['preise'] == null
            ? preise
            : [
                for (final x in p['preise'] as List)
                  Preis(x[0] as String, (x[1] as num).toDouble()),
              ],
        kartenverkauf: p['kauf'] as String? ?? kartenverkauf,
        quelle: p['quelle'] as String? ?? quelle,
        stand: p['stand'] as String? ?? stand,
        hinweis: p.containsKey('fische') || p.containsKey('hinweis')
            ? p['hinweis'] as String?
            : hinweis,
        lizenzUrl: p['url'] as String? ?? lizenzUrl,
        bezirk: bezirk,
        gemeinden: gemeinden,
        groesse: groesse,
        ausOsm: ausOsm,
        // `gruen: false` = nur Teil-Infos, noch kein Häkchen.
        geprueft: p['gruen'] != false,
        teilInfo: p['gruen'] == false,
        fischQuelle: p['fische'] == null
            ? fischQuelle
            : p['gruen'] != false
                ? FischQuelle.geprueft
                : FischQuelle.bekannt,
      );

  /// Kopie mit Bezirk und Gemeinden (für die geprüften Gewässer).
  Gewaesser mitOrt({required String bezirk, required List<String> gemeinden}) =>
      Gewaesser(
        id: id,
        name: name,
        typ: typ,
        land: land,
        ort: ort,
        position: position,
        beschreibung: beschreibung,
        fischarten: fischarten,
        preise: preise,
        kartenverkauf: kartenverkauf,
        quelle: quelle,
        stand: stand,
        hinweis: hinweis,
        lizenzUrl: lizenzUrl,
        bezirk: bezirk,
        gemeinden: gemeinden,
        groesse: groesse,
        geprueft: geprueft,
        teilInfo: teilInfo,
        ortUnbekannt: ortUnbekannt,
        ausOsm: ausOsm,
      );

  final String id;
  final String name;
  final GewaesserTyp typ;
  final Bundesland land;
  final String ort;

  /// Ungefähre Lage, für die Karte.
  final LatLng position;
  final String beschreibung;

  /// IDs aus `fische.dart`.
  final List<String> fischarten;

  /// Leer, wenn die Preise noch nicht bekannt sind.
  final List<Preis> preise;
  final String kartenverkauf;
  final String quelle;
  final String stand;
  final String? hinweis;

  /// Seite, auf der man die Lizenz kaufen oder Infos bekommt.
  final String? lizenzUrl;

  /// Politischer Bezirk, z. B. "Braunau am Inn".
  final String bezirk;

  /// Gemeinden, durch die das Gewässer fließt bzw. in denen es liegt.
  final List<String> gemeinden;

  /// km Länge im Bezirk (Fließgewässer) oder ha Fläche.
  final double? groesse;

  /// Eintrag stammt aus OpenStreetMap (Name ist dann nicht eindeutig).
  final bool ausOsm;

  /// Grünes Häkchen: Lizenzstelle und Fischarten sind belegt **und** die
  /// genaue Lage ist gegen die OpenStreetMap-Karte geprüft.
  final bool geprueft;

  /// Gelb: schon einiges belegt, aber noch nicht genug fürs Häkchen.
  final bool teilInfo;

  /// Nur von Hand bekannte Gewässer, deren genaue Lage fehlt: nicht auf der
  /// Karte.
  final bool ortUnbekannt;

  /// Kopie mit dem amtlichen Fischereirevier (gelb).
  Gewaesser mitRevier(String revier, String quellenangabe) => Gewaesser(
        id: id,
        name: name,
        typ: typ,
        land: land,
        ort: ort,
        position: position,
        beschreibung: beschreibung,
        fischarten: fischarten,
        preise: preise,
        kartenverkauf: kartenverkauf,
        quelle: quellenangabe,
        stand: stand,
        hinweis: 'Fischereirevier: $revier. Wer dort Karten verkauft, ist '
            'noch nicht geprüft.',
        lizenzUrl: lizenzUrl,
        bezirk: bezirk,
        gemeinden: gemeinden,
        groesse: groesse,
        ausOsm: ausOsm,
        teilInfo: true,
        fischQuelle: fischQuelle,
      );

  /// Kopie, deren genaue Lage unbekannt ist.
  Gewaesser ohneOrt() => mitOrt(bezirk: bezirk, gemeinden: gemeinden)
      ._unbekannt();

  Gewaesser _unbekannt() => Gewaesser(
        id: id,
        name: name,
        typ: typ,
        land: land,
        ort: ort,
        position: position,
        beschreibung: beschreibung,
        fischarten: fischarten,
        preise: preise,
        kartenverkauf: kartenverkauf,
        quelle: quelle,
        stand: stand,
        hinweis: hinweis,
        lizenzUrl: lizenzUrl,
        bezirk: bezirk,
        gemeinden: gemeinden,
        groesse: groesse,
        geprueft: geprueft,
        teilInfo: teilInfo,
        ortUnbekannt: true,
      );

  /// Zeichen vor dem Namen.
  String get marke => geprueft ? '✅ ' : teilInfo ? '🟡 ' : '';

  final FischQuelle fischQuelle;

  /// Eindeutiger Name für Fangbuch und Angeltage, z. B. "Mühlbach (Lochen)".
  String get anzeigeName {
    if (!ausOsm) return name;
    if (gemeinden.isEmpty) return trx('{} (Bezirk {})', [name, bezirk]);
    return '$name (${gemeinden.first})';
  }

  bool liegtIn(String gemeinde) => gemeinden.contains(gemeinde);

  String get preisKurz {
    if (preise.isEmpty) return !geprueft ? 'Lizenz ungeprüft' : 'Preis unbekannt';
    final tag = preise.where((p) => p.art == 'Tageskarte');
    final p = tag.isNotEmpty ? tag.first : preise.first;
    return '${p.art} ${p.euroText}';
  }
}

/// Typische Fischarten je Gewässertyp – nur ein Anhaltspunkt für Gewässer
/// ohne geprüfte Infos.
const typischeFische = <GewaesserTyp, List<String>>{
  GewaesserTyp.bach: ['bachforelle', 'regenbogenforelle', 'aitel', 'koppe',
    'elritze', 'aesche'],
  GewaesserTyp.fluss: ['barbe', 'nase', 'aitel', 'aesche', 'huchen', 'hecht',
    'zander', 'wels', 'brachse', 'rotauge', 'flussbarsch'],
  GewaesserTyp.kanal: ['aitel', 'rotauge', 'flussbarsch', 'hecht', 'karpfen'],
  GewaesserTyp.see: ['hecht', 'flussbarsch', 'reinanke', 'karpfen', 'schleie',
    'rotauge', 'rotfeder', 'brachse', 'zander'],
  GewaesserTyp.teich: ['karpfen', 'schleie', 'rotauge', 'rotfeder', 'hecht',
    'flussbarsch', 'karausche'],
};
