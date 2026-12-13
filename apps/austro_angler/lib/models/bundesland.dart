/// Alle neun Bundesländer plus Nachbarregionen (ab 1.1): Bayern, Südtirol,
/// Trentino; Urlaubsländer (ab 1.3): Slowenien, Tschechien, Kroatien.
/// Schwerpunkt bleibt Braunau (OÖ) und Salzburg.
enum Bundesland {
  wien('Wien', 'W'),
  noe('Niederösterreich', 'NÖ'),
  bgld('Burgenland', 'Bgld'),
  ooe('Oberösterreich', 'OÖ'),
  sbg('Salzburg', 'Sbg'),
  stmk('Steiermark', 'Stmk'),
  ktn('Kärnten', 'Ktn'),
  tirol('Tirol', 'T'),
  vbg('Vorarlberg', 'Vbg'),
  bayern('Bayern', 'BY', 'DE'),
  suedtirol('Südtirol', 'BZ', 'IT'),
  trentino('Trentino', 'TN', 'IT'),
  slowenien('Slowenien', 'SI', 'SI'),
  tschechien('Tschechien', 'CZ', 'CZ'),
  kroatien('Kroatien', 'HR', 'HR');

  const Bundesland(this.name, this.kurz, [this.staat = 'AT']);

  final String name;
  final String kurz;

  /// Staat: 'AT', 'DE', 'IT', 'SI', 'CZ' oder 'HR'.
  final String staat;

  bool get oesterreich => staat == 'AT';

  /// Urlaubsländer (Schalter „mehr_laender“) – ganze Staaten.
  bool get urlaubsland => staat == 'SI' || staat == 'CZ' || staat == 'HR';

  /// Flagge des Staats (für Fänge in der Community).
  String get flagge => switch (staat) {
        'DE' => '🇩🇪',
        'IT' => '🇮🇹',
        'SI' => '🇸🇮',
        'CZ' => '🇨🇿',
        'HR' => '🇭🇷',
        _ => '🇦🇹',
      };

  /// Regionen, für die es schon Orte und Gewässer aus OpenStreetMap gibt.
  static List<Bundesland> get mitOrtsdaten =>
      values.where((b) => b.oesterreich).toList();

  static Bundesland? ausName(String? name) {
    for (final b in values) {
      if (b.name == name) return b;
    }
    return null;
  }
}
