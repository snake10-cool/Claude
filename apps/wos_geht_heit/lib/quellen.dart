import 'dart:convert';

import 'package:html/parser.dart' as html;
import 'package:xml/xml.dart';

import 'modelle.dart';

const quelleGrund = 'Grundliste';
const quelleLinz = 'Linztermine';
const quelleTicketmaster = 'Ticketmaster';

String klartext(String s) =>
    (html.parseFragment(s).text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Nur echte Web-Adressen übernehmen.
String? webLink(String? s) {
  final u = Uri.tryParse((s ?? '').trim());
  if (u == null || !u.hasAuthority) return null;
  return u.scheme == 'http' || u.scheme == 'https' ? u.toString() : null;
}

// ---------------------------------------------------------------- Grundliste

List<Eintrag> grundLesen(String text) {
  final d = jsonDecode(text) as Map<String, dynamic>;
  Eintrag bauen(Map<String, dynamic> j, bool ausflug) => Eintrag(
        id: 'g:${j['name']}',
        name: j['name'] as String,
        ort: j['ort'] as String,
        land: j['land'] as String,
        kat: j['kat'] as String,
        dauer: j['dauer'] as int,
        merkmale: j['merkmale'] as String,
        text: j['text'] as String,
        link: j['link'] as String?,
        quelle: quelleGrund,
        monatVon: ausflug ? j['monatVon'] as int : 0,
        monatBis: ausflug ? j['monatBis'] as int : 0,
        termine: ausflug
            ? const []
            : [Termin(DateTime.parse(j['von'] as String), DateTime.parse(j['bis'] as String))],
      );
  return [
    for (final j in d['veranstaltungen'] as List) bauen(j as Map<String, dynamic>, false),
    for (final j in d['ausfluege'] as List) bauen(j as Map<String, dynamic>, true),
  ];
}

// --------------------------------------------------------------- Linztermine

/// Offene Daten der Stadt Linz (CC BY 4.0).
Uri linzAdresse(DateTime von, DateTime bis) {
  String tag(DateTime d) => d.toIso8601String().substring(0, 10);
  return Uri.https('www.linztermine.at', '/schnittstelle/downloads/events_xml.php', {
    'lt_datefrom': '${tag(von)} 00:00:00',
    'lt_dateuntil': '${tag(bis)} 23:59:59',
  });
}

const _linzKat = {
  'Konzerte & Unterhaltung': 'musik',
  'Klassische & traditionelle Musik': 'musik',
  'Party & Nightlife': 'musik',
  'Theater & Kabarett': 'kultur',
  'Musicals & Shows': 'kultur',
  'Filme & Kino': 'kultur',
  'Feste & Bälle': 'kultur',
  'Museen & Ausstellungen': 'museum',
  'Führungen & Touren': 'museum',
  'Wissen & Kurse': 'museum',
  'Märkte & Messen': 'messe',
  'Kulinarik': 'essen',
  'Kinder & Jugend': 'familie',
  'Spiel & Spaß': 'familie',
};

/// Die Schnittstelle meldet ISO-8859-1, liefert aber UTF-8. Darum bekommt
/// diese Funktion die rohen Bytes.
List<Eintrag> linzLesen(List<int> bytes) {
  final doc = XmlDocument.parse(utf8.decode(bytes, allowMalformed: true));
  final liste = <Eintrag>[];
  for (final e in doc.rootElement.findElements('event')) {
    String kind(String n) => klartext(e.getElement(n)?.innerText ?? '');
    final termine = <Termin>[];
    for (final d in e.findElements('date')) {
      final von = DateTime.tryParse(d.getAttribute('dFrom') ?? '');
      if (von == null) continue;
      var bis = DateTime.tryParse(d.getAttribute('dTo') ?? '') ?? von;
      // 23:59 heißt dort „Ende offen“, 00:00 bis 23:59 „ganzer Tag“.
      final offen = bis.hour == 23 && bis.minute == 59;
      final ganztags = offen && von.hour == 0 && von.minute == 0;
      if (bis.isBefore(von) || offen && !ganztags && nurTag(bis) == nurTag(von)) bis = von;
      termine.add(Termin(von, bis, zeit: !ganztags));
    }
    final name = kind('title');
    if (termine.isEmpty || name.isEmpty) continue;
    termine.sort((a, b) => a.von.compareTo(b.von));

    final tags = [
      for (final t in e.getElement('tags')?.findElements('tag') ?? <XmlElement>[])
        klartext(t.innerText),
    ];
    final kat = tags.map((t) => _linzKat[t]).nonNulls.firstOrNull ?? 'sonst';
    String? link;
    for (final l in e.getElement('links')?.findElements('link') ?? <XmlElement>[]) {
      final u = webLink(l.getElement('url')?.innerText);
      if (u == null) continue;
      link ??= u;
      if (l.getElement('info')?.innerText.contains('Linztermine') ?? false) link = u;
    }
    final ort = kind('location');
    liste.add(Eintrag(
      id: 'l:${e.getAttribute('id')}',
      name: name,
      ort: ort.isEmpty ? 'Linz' : (ort.contains('Linz') ? ort : '$ort, Linz'),
      land: 'O',
      kat: kat,
      termine: termine,
      dauer: _dauer(termine.first),
      merkmale: [
        if (e.getAttribute('freeofcharge') == '1') 'g',
        if (e.getAttribute('properforchildren') == '1') 'k',
        if (tags.any({'Museen & Ausstellungen', 'Theater & Kabarett', 'Filme & Kino'}.contains)) 'r',
      ].join(),
      text: kind('description'),
      link: link?.replaceFirst('http://www.linztermine.at', 'https://www.linztermine.at'),
      quelle: quelleLinz,
    ));
  }
  return liste;
}

int? _dauer(Termin t) {
  final min = t.bis.difference(t.von).inMinutes;
  if (min <= 0 || !t.zeit) return null;
  if (min <= 120) return 1;
  return min <= 300 ? 2 : null; // länger = meist Öffnungszeiten
}

// -------------------------------------------------------------- Ticketmaster

Uri ticketmasterAdresse(String schluessel, DateTime ab, int seite) =>
    Uri.https('app.ticketmaster.com', '/discovery/v2/events.json', {
      'apikey': schluessel,
      'countryCode': 'AT',
      'locale': '*',
      'sort': 'date,asc',
      'size': '200',
      'page': '$seite',
      'startDateTime': '${ab.toIso8601String().substring(0, 10)}T00:00:00Z',
    });

const _tmKat = {
  'Music': 'musik',
  'Musik': 'musik',
  'Sports': 'sport',
  'Sport': 'sport',
  'Arts & Theatre': 'kultur',
  'Family': 'familie',
};

/// Liefert Einträge und Anzahl der Seiten. Doppelte Termine derselben Show am
/// selben Ort werden zusammengefasst.
(List<Eintrag>, int) ticketmasterLesen(String text) {
  final d = jsonDecode(text) as Map<String, dynamic>;
  final seiten = ((d['page'] as Map?)?['totalPages'] as num?)?.toInt() ?? 1;
  final gruppen = <String, Eintrag>{};
  for (final roh in ((d['_embedded'] as Map?)?['events'] as List?) ?? const []) {
    final e = roh as Map;
    final daten = e['dates'] as Map?, start = daten?['start'] as Map?;
    final status = (daten?['status'] as Map?)?['code'];
    final tag = start?['localDate'] as String?;
    if (status == 'cancelled' || status == 'postponed' || tag == null) continue;
    final zeit = start?['localTime'] as String?;
    final von = DateTime.tryParse(zeit == null ? tag : '$tag $zeit');
    final name = (e['name'] as String? ?? '').trim();
    if (von == null || name.isEmpty) continue;
    final bisTag = DateTime.tryParse((daten?['end'] as Map?)?['localDate'] as String? ?? '');
    final bis = bisTag != null && bisTag.isAfter(von) ? bisTag : von;

    final platz = (((e['_embedded'] as Map?)?['venues'] as List?)?.firstOrNull as Map?) ?? const {};
    final stadt = (platz['city'] as Map?)?['name'] as String? ?? '';
    final halle = platz['name'] as String? ?? '';
    final ort = halle.isEmpty || halle.contains(stadt) && stadt.isNotEmpty
        ? (halle.isEmpty ? stadt : halle)
        : (stadt.isEmpty ? halle : '$halle, $stadt');
    final segment = (((e['classifications'] as List?)?.firstOrNull as Map?)?['segment'] as Map?)?['name'];
    final neu = Eintrag(
      id: 't:${schluesselwort('$name|$ort')}',
      name: name,
      ort: ort.isEmpty ? 'Österreich' : ort,
      land: landAus(
        (platz['state'] as Map?)?['name'] as String?,
        platz['postalCode'] as String?,
        stadt,
      ),
      kat: _tmKat[segment] ?? 'sonst',
      termine: [Termin(von, bis, zeit: zeit != null && bis == von)],
      text: klartext(e['info'] as String? ?? ''),
      link: webLink(e['url'] as String?),
      quelle: quelleTicketmaster,
    );
    final alt = gruppen[neu.id];
    gruppen[neu.id] = alt == null ? neu : zusammen(alt, neu);
  }
  return (gruppen.values.toList(), seiten);
}

/// Bundesland aus Name, Postleitzahl oder Stadt. Leer, wenn unklar.
String landAus(String? name, String? plz, String stadt) {
  const englisch = {
    'Vienna': 'W', 'Lower Austria': 'N', 'Upper Austria': 'O', //
    'Styria': 'St', 'Carinthia': 'K', 'Tyrol': 'T',
  };
  for (final l in laender.entries) {
    if (l.value == name) return l.key;
  }
  if (englisch[name] case final l?) return l;
  const staedte = {
    'Wien': 'W', 'Vienna': 'W', 'Linz': 'O', 'Wels': 'O', 'Graz': 'St', //
    'Salzburg': 'S', 'Innsbruck': 'T', 'Klagenfurt': 'K', 'Villach': 'K',
    'Bregenz': 'V', 'Dornbirn': 'V', 'Eisenstadt': 'B', 'St. Pölten': 'N',
  };
  if (staedte[stadt] case final l?) return l;
  final n = int.tryParse(plz?.trim() ?? '');
  if (n == null || n < 1000 || n > 9999) return '';
  // Postleitzahlen folgen den Landesgrenzen nur grob.
  return switch (n) {
    < 2000 => 'W',
    2421 || 2422 || 2423 || 2424 || 2425 || 2443 || 2473 || 2474 || 2475 => 'B',
    < 4000 => 'N',
    4300 || 4303 || 4392 || 4431 || 4432 || 4441 || 4482 => 'N',
    < 5000 => 'O',
    >= 5120 && < 5150 || >= 5211 && < 5320 || 5360 => 'O',
    < 6000 => 'S',
    < 6700 => 'T',
    < 7000 => 'V',
    < 8000 => 'B',
    < 9000 => 'St',
    >= 9900 => 'T',
    _ => 'K',
  };
}

// ------------------------------------------------------------ Zusammenführen

String schluesselwort(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9äöüß|]'), '');

Eintrag zusammen(Eintrag a, Eintrag b) {
  final termine = {
    for (final t in [...a.termine, ...b.termine]) '${t.von}|${t.bis}': t,
  }.values.toList()
    ..sort((x, y) => x.von.compareTo(y.von));
  return a.mitTerminen(termine);
}

/// Fasst gleiche IDs zusammen und lässt Einträge der Grundliste weg, wenn eine
/// Live-Quelle dieselbe Veranstaltung kennt.
List<Eintrag> mischen(Iterable<Eintrag> alle) {
  final nachId = <String, Eintrag>{};
  for (final e in alle) {
    final alt = nachId[e.id];
    nachId[e.id] = alt == null || e.istAusflug ? e : zusammen(alt, e);
  }
  final live = {
    for (final e in nachId.values)
      if (e.quelle != quelleGrund) schluesselwort(e.name),
  };
  return [
    for (final e in nachId.values)
      if (e.quelle != quelleGrund || e.istAusflug || !live.contains(schluesselwort(e.name))) e,
  ];
}
