import '../models/bundesland.dart';
import '../models/gewaesser.dart';
import '../services/fern_konfig.dart';

/// Orts- und Gewässernamen in Südtirol: Deutsch, Italienisch oder beides
/// (ab 1.3, Schalter „ortsnamen“, Einstellung im Speicher).
enum OrtsnamenArt {
  deutsch('Deutsch'),
  italienisch('Italiano'),
  beide('Beides');

  const OrtsnamenArt(this.titel);
  final String titel;
}

/// Aktuelle Einstellung (setzt der Speicher beim Laden und Ändern).
OrtsnamenArt ortsnamenArt = OrtsnamenArt.deutsch;

/// Die wichtigsten amtlichen Namenspaare (Deutsch → Italienisch).
const ortsnamenSuedtirol = <String, String>{
  // Orte
  'Bozen': 'Bolzano',
  'Meran': 'Merano',
  'Brixen': 'Bressanone',
  'Bruneck': 'Brunico',
  'Sterzing': 'Vipiteno',
  'Schlanders': 'Silandro',
  'Klausen': 'Chiusa',
  'Leifers': 'Laives',
  'Eppan': 'Appiano',
  'Kaltern': 'Caldaro',
  'Neumarkt': 'Egna',
  'Auer': 'Ora',
  'Naturns': 'Naturno',
  'Latsch': 'Laces',
  'Mals': 'Malles Venosta',
  'Glurns': 'Glorenza',
  'Prad am Stilfserjoch': 'Prato allo Stelvio',
  'Graun im Vinschgau': 'Curon Venosta',
  'Sand in Taufers': 'Campo Tures',
  'Innichen': 'San Candido',
  'Toblach': 'Dobbiaco',
  'Welsberg': 'Monguelfo',
  'Olang': 'Valdaora',
  'St. Ulrich': 'Ortisei',
  'Wolkenstein': 'Selva di Val Gardena',
  'Kastelruth': 'Castelrotto',
  'St. Leonhard in Passeier': 'San Leonardo in Passiria',
  // Täler
  'Vinschgau': 'Val Venosta',
  'Pustertal': 'Val Pusteria',
  'Gröden': 'Val Gardena',
  'Passeiertal': 'Val Passiria',
  'Ahrntal': 'Valle Aurina',
  // Gewässer
  'Etsch': 'Adige',
  'Eisack': 'Isarco',
  'Rienz': 'Rienza',
  'Ahr': 'Aurino',
  'Passer': 'Passirio',
  'Talfer': 'Talvera',
  'Reschensee': 'Lago di Resia',
  'Haidersee': 'Lago della Muta',
  'Kalterer See': 'Lago di Caldaro',
  'Montiggler See': 'Lago di Monticolo',
  'Pragser Wildsee': 'Lago di Braies',
  'Antholzer See': 'Lago di Anterselva',
};

final _italienischNachDeutsch = {
  for (final e in ortsnamenSuedtirol.entries) e.value: e.key,
};

/// Längste Namen zuerst, damit „Kalterer See“ vor „Kaltern“ passt.
final _muster = () {
  final namen = {...ortsnamenSuedtirol.keys, ...ortsnamenSuedtirol.values}
      .toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  const rand = r'[\wÄÖÜäöüß]';
  return RegExp('(?<!$rand)(${namen.map(RegExp.escape).join('|')})(?!$rand)');
}();

/// Ersetzt bekannte Namen in [text] nach [art]. Unbekanntes bleibt.
String ortsname(String text, OrtsnamenArt art) => text.replaceAllMapped(
      _muster,
      (m) {
        final n = m[0]!;
        final de = _italienischNachDeutsch[n] ?? n;
        final it = ortsnamenSuedtirol[de] ?? n;
        if (de == it) return n;
        return switch (art) {
          OrtsnamenArt.deutsch => de,
          OrtsnamenArt.italienisch => it,
          OrtsnamenArt.beide => '$de/$it',
        };
      },
    );

/// Für die Anzeige: nur in Südtirol und nur mit Schalter „ortsnamen“.
String ortsnameFuer(Bundesland land, String text) =>
    land == Bundesland.suedtirol && funktionAn('ortsnamen')
        ? ortsname(text, ortsnamenArt)
        : text;

extension GewaesserOrtsnamen on Gewaesser {
  /// Name und Ort mit Südtiroler Ortsnamen nach Einstellung (nur Anzeige –
  /// gespeichert wird immer [Gewaesser.anzeigeName]).
  String get nameAnzeige => ortsnameFuer(land, name);
  String get ortAnzeige => ortsnameFuer(land, ort);
}
