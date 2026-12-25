/// Bundesländer: Kürzel → Name.
const laender = {
  'W': 'Wien',
  'N': 'Niederösterreich',
  'B': 'Burgenland',
  'O': 'Oberösterreich',
  'S': 'Salzburg',
  'St': 'Steiermark',
  'K': 'Kärnten',
  'T': 'Tirol',
  'V': 'Vorarlberg',
};

const kategorien = {
  'musik': 'Musik & Party',
  'kultur': 'Kultur & Bühne',
  'sport': 'Sport',
  'messe': 'Markt & Messe',
  'essen': 'Essen & Trinken',
  'natur': 'Natur & Wandern',
  'berg': 'Berg & Aussicht',
  'burg': 'Burg & Schloss',
  'museum': 'Museum & Wissen',
  'familie': 'Familie & Freizeit',
  'sonst': 'Sonstiges',
};

const merkmalNamen = {'g': 'Gratis', 'k': 'Mit Kindern', 'r': 'Bei Regen'};
const dauerNamen = {1: 'Bis 2 Stunden', 2: 'Halber Tag', 3: 'Ganzer Tag'};
const monate = [
  'Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', //
  'August', 'September', 'Oktober', 'November', 'Dezember',
];
const _tage = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

DateTime nurTag(DateTime d) => DateTime(d.year, d.month, d.day);
String _zwei(int n) => n.toString().padLeft(2, '0');
String uhrzeit(DateTime d) => '${_zwei(d.hour)}:${_zwei(d.minute)}';
String tagText(DateTime d) =>
    '${_tage[d.weekday - 1]}, ${d.day}. ${monate[d.month - 1]} ${d.year}';

/// Ein einzelner Termin. [zeit] ist false, wenn nur der Tag bekannt ist.
class Termin {
  const Termin(this.von, this.bis, {this.zeit = false});
  final DateTime von;
  final DateTime bis;
  final bool zeit;

  /// Vorbei? Ohne bekanntes Ende gilt eine Veranstaltung drei Stunden lang.
  bool vorbei(DateTime jetzt) => zeit
      ? (bis.isAfter(von) ? bis : von.add(const Duration(hours: 3))).isBefore(jetzt)
      : nurTag(bis).isBefore(nurTag(jetzt));

  bool trifft(DateTime a, DateTime? b) =>
      !nurTag(bis).isBefore(a) && (b == null || !nurTag(von).isAfter(b));

  String get text {
    final mehrtaegig = nurTag(bis) != nurTag(von);
    if (!zeit) return mehrtaegig ? '${tagText(von)} bis ${tagText(bis)}' : tagText(von);
    if (mehrtaegig && bis.difference(von).inHours >= 20) {
      return '${tagText(von)}, ${uhrzeit(von)} bis ${tagText(bis)}, ${uhrzeit(bis)}';
    }
    final ende = bis.isAfter(von) ? ' bis ${uhrzeit(bis)}' : ' Uhr';
    return '${tagText(von)}, ${uhrzeit(von)}$ende';
  }
}

/// Veranstaltung (mit [termine]) oder Ausflugsziel (mit Saison-Monaten).
class Eintrag {
  const Eintrag({
    required this.id,
    required this.name,
    required this.ort,
    required this.land,
    required this.kat,
    required this.quelle,
    this.termine = const [],
    this.monatVon = 0,
    this.monatBis = 0,
    this.dauer,
    this.merkmale = '',
    this.text = '',
    this.link,
  });

  final String id, name, ort, land, kat, quelle, merkmale, text;
  final List<Termin> termine;
  final int monatVon, monatBis;
  final int? dauer;
  final String? link;

  bool get istAusflug => monatVon > 0;
  bool get vorlaeufig => merkmale.contains('v');
  String get landName => laender[land] ?? '';
  String get ortText =>
      landName.isEmpty || ort.contains(landName) ? ort : '$ort, $landName';
  String get saison => monatVon == 1 && monatBis == 12
      ? 'Ganzjährig'
      : 'Etwa ${monate[monatVon - 1]} bis ${monate[monatBis - 1]}';

  /// Erster Termin, der in den Zeitraum fällt.
  Termin? terminAb(DateTime a, [DateTime? b]) {
    for (final t in termine) {
      if (t.trifft(a, b)) return t;
    }
    return null;
  }

  bool offenZwischen(DateTime a, DateTime? b) {
    if (monatVon == 1 && monatBis == 12) return true;
    for (var i = 0; i < 12; i++) {
      final m = DateTime(a.year, a.month + i);
      if (b != null && m.isAfter(b)) return false;
      if (m.month >= monatVon && m.month <= monatBis) return true;
    }
    return false;
  }

  Eintrag mitTerminen(List<Termin> neue) => Eintrag(
        id: id, name: name, ort: ort, land: land, kat: kat, quelle: quelle, //
        termine: neue, dauer: dauer, merkmale: merkmale, text: text, link: link,
      );
}
