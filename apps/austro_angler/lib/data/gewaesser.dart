import 'package:latlong2/latlong.dart';

import '../models/bundesland.dart';
import '../models/gewaesser.dart';

/// Gewässer im Bezirk Braunau und Umgebung (Innviertel, Flachgau).
///
/// Preise stammen aus öffentlichen Angaben der Vereine/Verbände
/// (Recherche Oktober 2026) und können sich jedes Jahr ändern.
/// Positionen sind ungefähr. Neue Gewässer können Nutzer in der App melden.
const gewaesserListe = <Gewaesser>[
  // ── Oberösterreich ──
  Gewaesser(
    id: 'inn-braunau',
    name: 'Inn bei Braunau',
    typ: GewaesserTyp.fluss,
    land: Bundesland.ooe,
    ort: 'Braunau am Inn',
    position: LatLng(48.24378, 13.00565),
    beschreibung: 'Revier Inn-Braunau von der Salzachmündung bis Obernberg. '
        'Großer Fluss mit Stauräumen, bekannt für Zander, Hecht und Waller.',
    fischarten: ['zander', 'hecht', 'wels', 'karpfen', 'brachse', 'aitel',
      'flussbarsch', 'barbe'],
    preise: [Preis('Tageskarte', 22), Preis('Wochenkarte', 44)],
    kartenverkauf:
        'Fa. Hauser, Salzburgerstraße 5, Braunau – oder online über hejfish.',
    quelle: 'Oö. Landesfischereiverband (lfvooe.at)',
    stand: '2026',
    lizenzUrl: 'https://www.lfvooe.at/reviere-und-gewaesser/inn-braunau/innfluss-bei-braunau/',
  ),
  Gewaesser(
    id: 'mattig-schalchen',
    name: 'Mattig (Schalchen/Mattighofen)',
    typ: GewaesserTyp.bach,
    land: Bundesland.ooe,
    ort: 'Schalchen – Mattighofen',
    position: LatLng(48.1075, 13.13738),
    beschreibung: 'Oberer Teil der Mattig im Revier Mattig des Oö. '
        'Landesfischereiverbands.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'aesche', 'aitel',
      'barbe', 'koppe'],
    preise: [Preis('Tageskarte', 25), Preis('Tageskarte SAC-Mitglieder', 20),
      Preis('Tageskarte Jugend', 16)],
    kartenverkauf: 'Fotostudio Fesl in Mattighofen (Sa geschlossen), am '
        'Baggersee Pfaffstätt oder online über hejfish.',
    quelle: 'lfvooe.at / sac-schalchen.com',
    stand: '2026',
    lizenzUrl: 'https://www.sac-schalchen.com/bestimmungen-tageskarten-und-preise/mattig/',
  ),
  Gewaesser(
    id: 'schwemmbach',
    name: 'Schwemmbach (Scheiterbach)',
    typ: GewaesserTyp.bach,
    land: Bundesland.ooe,
    ort: 'Kobernaußerwald – Uttendorf',
    position: LatLng(48.11484, 13.15596),
    beschreibung: 'Ca. 35 km langer Forellenbach aus dem Kobernaußerwald, '
        'mündet bei Uttendorf in die Mattig. Teil des Reviers Mattig.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'koppe', 'elritze'],
    preise: [],
    kartenverkauf: 'SAC Schalchen / Revier Mattig – bitte prüfen',
    quelle: 'lfvooe.at',
    stand: '2026',
    hinweis: 'Preis bitte beim SAC Schalchen erfragen – gerne melden!',
    lizenzUrl: 'https://www.lfvooe.at/reviere-und-gewaesser/mattig/',
  ),
  Gewaesser(
    id: 'enknach',
    name: 'Enknach (Bach)',
    typ: GewaesserTyp.bach,
    land: Bundesland.ooe,
    ort: 'Neukirchen an der Enknach – Braunau',
    position: LatLng(48.2325, 13.02005),
    beschreibung: 'Kleiner Salmonidenbach, der bei Braunau-Ranshofen in den '
        'Inn mündet.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'aitel', 'koppe'],
    preise: [Preis('Tageskarte', 20), Preis('Tageskarte Mitglieder', 12)],
    kartenverkauf: 'SAC Mattig: Fa. Hauser, Braunau – oder online über '
        'hejfish.',
    quelle: 'sac-mattig.at / hejfish.com',
    stand: 'Saison 16.3. – 30.11.',
    lizenzUrl: 'https://www.hejfish.com/d/1125-enknach-bach',
  ),
  Gewaesser(
    id: 'enknach-teiche',
    name: 'Enknach-Teiche',
    typ: GewaesserTyp.teich,
    land: Bundesland.ooe,
    ort: 'Braunau am Inn',
    position: LatLng(48.235, 13.055),
    beschreibung: 'Vereinsteiche des SAC Mattig – gut für Karpfen, Schleie '
        'und Hecht, auch für Anfänger.',
    fischarten: ['karpfen', 'schleie', 'hecht', 'zander', 'rotauge',
      'rotfeder', 'flussbarsch'],
    preise: [Preis('Tageskarte', 25), Preis('Tageskarte Mitglieder', 15)],
    kartenverkauf: 'SAC Mattig: Fa. Hauser, Braunau – oder online über '
        'hejfish.',
    quelle: 'sac-mattig.at / hejfish.com',
    stand: 'Ganzjährig, im Mai Fischverbot',
    lizenzUrl: 'https://www.hejfish.com/d/1126-enknach-teiche',
  ),
  Gewaesser(
    id: 'baggersee-pfaffstaett',
    name: 'Baggersee Pfaffstätt',
    typ: GewaesserTyp.teich,
    land: Bundesland.ooe,
    ort: 'Pfaffstätt',
    position: LatLng(48.06363, 13.14308),
    beschreibung: 'Baggersee des Schalchner Angler Clubs, beliebt für '
        'Karpfen.',
    fischarten: ['karpfen', 'hecht', 'zander', 'schleie', 'flussbarsch',
      'rotauge', 'wels'],
    preise: [
      Preis('Tageskarte', 50),
      Preis('Tageskarte SAC-Mitglieder', 30),
      Preis('Tageskarte Jugend', 25),
    ],
    kartenverkauf: 'Direkt am Baggersee (meist nachmittags), Fotostudio Fesl '
        'Mattighofen oder online.',
    quelle: 'sac-schalchen.com',
    stand: '2026',
    lizenzUrl: 'https://www.sac-schalchen.com/bestimmungen-tageskarten-und-preise/baggersee/',
  ),
  Gewaesser(
    id: 'kuehbach-moserweiher',
    name: 'Kühbach & Moserweiher',
    typ: GewaesserTyp.teich,
    land: Bundesland.ooe,
    ort: 'Schalchen',
    position: LatLng(48.10488, 13.148),
    beschreibung: 'Bach und Weiher des Schalchner Angler Clubs.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'karpfen', 'schleie'],
    preise: [
      Preis('Tageskarte', 40),
      Preis('Tageskarte SAC-Mitglieder', 30),
      Preis('Tageskarte Jugend', 20),
    ],
    kartenverkauf: 'Fotostudio Fesl Mattighofen oder online.',
    quelle: 'sac-schalchen.com',
    stand: '2026',
    lizenzUrl: 'https://www.sac-schalchen.com/bestimmungen-tageskarten-und-preise/kartenpreise/',
  ),
  Gewaesser(
    id: 'holzoestersee',
    name: 'Holzöstersee',
    typ: GewaesserTyp.see,
    land: Bundesland.ooe,
    ort: 'Franking',
    position: LatLng(48.05831, 12.90071),
    beschreibung: 'Moorsee der Oberinnviertler Seenplatte, Raubfischgewässer.',
    fischarten: ['hecht', 'zander', 'karpfen', 'schleie', 'flussbarsch',
      'rotfeder', 'wels'],
    preise: [
      Preis('Tageskarte (4–22 Uhr)', 25),
      Preis('Nachtkarte', 30),
      Preis('24-Stunden-Karte', 35),
      Preis('Wochenkarte', 60),
      Preis('2-Wochen-Karte', 80),
      Preis('Monatskarte', 100),
      Preis('Jahreskarte', 260),
    ],
    kartenverkauf: 'Gemeindeamt Franking, Mo – Fr 8 – 12 Uhr.',
    quelle: 'franking.ooe.gv.at',
    stand: '2026, ganzjährig',
    lizenzUrl: 'https://www.franking.ooe.gv.at/Unser_Ort/Fischen_am_Holzoestersee',
  ),
  Gewaesser(
    id: 'muehlheimer-ache',
    name: 'Mühlheimer Ache (Waldzeller Ache)',
    typ: GewaesserTyp.bach,
    land: Bundesland.ooe,
    ort: 'Altheim',
    position: LatLng(48.24072, 13.24279),
    beschreibung: 'Revier Ache-Altheim: abwechslungsreicher Bach mit sehr '
        'gutem Bestand an Bachforelle, Regenbogenforelle, Äsche und Barbe.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'aesche', 'barbe'],
    preise: [Preis('Tageskarte', 85)],
    kartenverkauf: 'Hotel Zillners Einkehr, Stadtplatz 13, Altheim, '
        'Tel. 07723 42269.',
    quelle: 'zillners-einkehr.at',
    stand: 'Saison Anfang April – Ende November',
    hinweis: 'Nur Fliegenfischen (Trockenfliege oder Nymphe).',
    lizenzUrl: 'https://www.zillners-einkehr.at/muehlheimer-ache/',
  ),
  Gewaesser(
    id: 'antiesen',
    name: 'Antiesen',
    typ: GewaesserTyp.bach,
    land: Bundesland.ooe,
    ort: 'Bezirk Ried im Innkreis',
    position: LatLng(48.24945, 13.45937),
    beschreibung: 'Hauptfluss des Bezirks Ried, ca. 45 km lang, mündet in '
        'den Inn. Revier Antiesen-Gurtenbach.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'aesche', 'aitel',
      'barbe'],
    preise: [],
    kartenverkauf: 'Bitte prüfen (lfvooe.at → Revier Antiesen-Gurtenbach)',
    quelle: 'lfvooe.at',
    stand: '–',
    hinweis: 'Preise fehlen noch – gerne melden!',
    lizenzUrl: 'https://www.lfvooe.at/reviere-und-gewaesser/antiesen-gurtenbach/',
  ),
  Gewaesser(
    id: 'inn-schaerding',
    name: 'Inn bei Schärding',
    typ: GewaesserTyp.fluss,
    land: Bundesland.ooe,
    ort: 'Schärding',
    position: LatLng(48.46361, 13.43016),
    beschreibung: 'Inn-Abschnitt bei der Barockstadt Schärding.',
    fischarten: ['zander', 'hecht', 'wels', 'rapfen', 'barbe', 'aitel',
      'brachse', 'karpfen'],
    preise: [Preis('Tageskarte', 15), Preis('Saisonkarte', 50)],
    kartenverkauf: 'Fischereiverein Schärding',
    quelle: 'pyrofish.at',
    stand: '2026',
  ),
  Gewaesser(
    id: 'salzach-ooe',
    name: 'Salzach (OÖ-Ufer)',
    typ: GewaesserTyp.fluss,
    land: Bundesland.ooe,
    ort: 'Ostermiething – Hochburg-Ach',
    position: LatLng(48.05956, 12.78083),
    beschreibung:
        'Grenzfluss zu Bayern, kräftige Strömung, kühles Gletscherwasser.',
    fischarten: ['aesche', 'bachforelle', 'regenbogenforelle', 'huchen',
      'aitel', 'barbe', 'aalrutte'],
    preise: [Preis('Tageskarte', 16)],
    kartenverkauf: 'Angelsport Kinzl',
    quelle: 'angelsport-kinzl.at',
    stand: '2026',
    lizenzUrl: 'https://www.angelsport-kinzl.at/gew%C3%A4sserinfo-angelkarten/salzach/',
  ),
  Gewaesser(
    id: 'hoellerersee',
    name: 'Höllerersee',
    typ: GewaesserTyp.see,
    land: Bundesland.ooe,
    ort: 'Ibmer Seengebiet',
    position: LatLng(48.02603, 12.8898),
    beschreibung: 'Kleiner Moorsee im Ibmer Seengebiet, auch Nachtfischen.',
    fischarten: ['hecht', 'karpfen', 'schleie', 'zander', 'flussbarsch',
      'brachse'],
    preise: [
      Preis('Tageskarte', 20),
      Preis('Nachtkarte', 25),
      Preis('Wochenkarte', 45),
      Preis('Monatskarte', 60),
      Preis('Jahreskarte', 120),
      Preis('Jahreskarte Kinder', 50),
    ],
    kartenverkauf: 'Oö. Landesfischereiverband / hejfish',
    quelle: 'Oö. Landesfischereiverband (lfvooe.at)',
    stand: '2026',
    lizenzUrl: 'https://www.lfvooe.at/reviere-und-gewaesser/salzach/hoellerersee-2/',
  ),
  Gewaesser(
    id: 'ibmer-moor',
    name: 'Ibmer Moor / Heratinger See',
    typ: GewaesserTyp.moor,
    land: Bundesland.ooe,
    ort: 'Eggelsberg – Franking',
    position: LatLng(48.07007, 12.95026),
    beschreibung: 'Größtes Moorgebiet Österreichs mit mehreren Seen. '
        'Teilweise Naturschutzgebiet – Regeln vor Ort beachten!',
    fischarten: ['hecht', 'karpfen', 'schleie', 'flussbarsch'],
    preise: [],
    kartenverkauf: 'Bitte prüfen',
    quelle: '–',
    stand: '–',
    hinweis: 'Preise und Kartenverkauf fehlen noch – gerne melden!',
  ),
  Gewaesser(
    id: 'mattig',
    name: 'Mattig (SAC Mattig, Braunau)',
    typ: GewaesserTyp.bach,
    land: Bundesland.ooe,
    ort: 'Mattighofen – Braunau',
    position: LatLng(48.25737, 13.06491),
    beschreibung: 'Fließt vom Grabensee durch das Mattigtal und mündet bei '
        'Braunau in den Inn. Ab Mattighofen Forellen- und Äschenregion.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'aesche', 'aitel',
      'barbe', 'koppe'],
    preise: [Preis('Tageskarte', 28), Preis('Tageskarte Mitglieder', 17)],
    kartenverkauf: 'SAC Mattig: Fa. Hauser, Salzburgerstraße 5, Braunau – '
        'oder online über hejfish.',
    quelle: 'sac-mattig.at / hejfish.com',
    stand: 'Saison 16.3. – 31.10.',
    lizenzUrl: 'https://sac-mattig.at/karten/',
  ),
  Gewaesser(
    id: 'mondsee',
    name: 'Mondsee',
    typ: GewaesserTyp.see,
    land: Bundesland.ooe,
    ort: 'Mondsee',
    position: LatLng(47.82551, 13.37998),
    beschreibung: 'Warmer Salzkammergutsee, Reinanken, Hechte, Seeforellen.',
    fischarten: ['reinanke', 'hecht', 'seeforelle', 'zander', 'karpfen',
      'flussbarsch', 'aalrutte'],
    preise: [Preis('Tageskarte', 29)],
    kartenverkauf: 'Fischereiverein Salzkammergut',
    quelle: 'fischereiverein-salzkammergut.at',
    stand: '2026',
    hinweis: 'Preis bitte prüfen.',
    lizenzUrl: 'https://www.fischereiverein-salzkammergut.at/lizenzen-und-preise/',
  ),
  Gewaesser(
    id: 'attersee',
    name: 'Attersee',
    typ: GewaesserTyp.see,
    land: Bundesland.ooe,
    ort: 'Seewalchen – Unterach',
    position: LatLng(47.86994, 13.54463),
    beschreibung: 'Größter See ganz in Österreich, sehr klar und tief.',
    fischarten: ['reinanke', 'seeforelle', 'seesaibling', 'hecht',
      'flussbarsch', 'aalrutte'],
    preise: [],
    kartenverkauf: 'Fischereirevier Attersee (fischereirevier-attersee.at)',
    quelle: 'fischereirevier-attersee.at',
    stand: '2026',
    hinweis: 'Preise siehe Revier-Website.',
    lizenzUrl: 'https://fischereirevier-attersee.at/lizenzpreise/',
  ),
  // ── Salzburg ──
  Gewaesser(
    id: 'obertrumer-see',
    name: 'Obertrumer See',
    typ: GewaesserTyp.see,
    land: Bundesland.sbg,
    ort: 'Obertrum am See',
    position: LatLng(47.9619, 13.08504),
    beschreibung: 'Einer der drei Trumer Seen im Salzburger Flachgau.',
    fischarten: ['hecht', 'zander', 'reinanke', 'karpfen', 'schleie',
      'flussbarsch', 'wels'],
    preise: [Preis('Tageskarte', 20)],
    kartenverkauf: 'Siehe fischen.fischereiverband.at',
    quelle: 'Salzburger Fischereiverband',
    stand: 'Saison 1.5. – 31.10.2026',
    hinweis: 'Zusätzlich nötig: Salzburger Fischerkarte oder Gastfischerkarte.',
    lizenzUrl: 'https://fischen.fischereiverband.at/flachgau',
  ),
  Gewaesser(
    id: 'mattsee',
    name: 'Mattsee',
    typ: GewaesserTyp.see,
    land: Bundesland.sbg,
    ort: 'Mattsee',
    position: LatLng(47.98187, 13.1171),
    beschreibung: 'Größter der Trumer Seen, an der Grenze zu Oberösterreich.',
    fischarten: ['hecht', 'zander', 'reinanke', 'karpfen', 'schleie',
      'flussbarsch', 'wels'],
    preise: [Preis('Tageskarte', 20)],
    kartenverkauf: 'Fischerinnung Mattsee',
    quelle: 'fischerinnung-mattsee.at',
    stand: 'Saison 1.5. – 31.10.2026',
    hinweis: 'Zusätzlich nötig: Salzburger Fischerkarte oder Gastfischerkarte.',
    lizenzUrl: 'https://www.fischerinnung-mattsee.at/',
  ),
  Gewaesser(
    id: 'grabensee',
    name: 'Grabensee',
    typ: GewaesserTyp.see,
    land: Bundesland.sbg,
    ort: 'Perwang am Grabensee',
    position: LatLng(47.99077, 13.09352),
    beschreibung: 'Kleinster Trumer See, Uferfischen mit privater Erlaubnis.',
    fischarten: ['hecht', 'karpfen', 'schleie', 'flussbarsch'],
    preise: [],
    kartenverkauf: 'Saison-, Monats- und 2-Wochen-Karten bei Manfred Kainz '
        '(Bartlbauer), Edt 8, 5166 Perwang – ab Ende April.',
    quelle: 'Salzburger Fischereiverband',
    stand: '2026',
    hinweis: 'Keine Tageskarten, Preise bitte direkt erfragen.',
  ),
  Gewaesser(
    id: 'wallersee',
    name: 'Wallersee',
    typ: GewaesserTyp.see,
    land: Bundesland.sbg,
    ort: 'Seekirchen am Wallersee',
    position: LatLng(47.91425, 13.1685),
    beschreibung: 'Großer Flachgauer See mit Fischach als Abfluss.',
    fischarten: ['hecht', 'zander', 'reinanke', 'karpfen', 'schleie',
      'flussbarsch', 'wels', 'brachse'],
    preise: [Preis('Tageskarte', 25)],
    kartenverkauf: 'Siehe o-fischer.at',
    quelle: 'o-fischer.at',
    stand: '2026',
    lizenzUrl: 'https://o-fischer.at/fischen-angeln-wallersee/',
  ),
  Gewaesser(
    id: 'fischach-seekirchen',
    name: 'Fischach (Seekirchen)',
    typ: GewaesserTyp.fluss,
    land: Bundesland.sbg,
    ort: 'Seekirchen am Wallersee',
    position: LatLng(47.88533, 13.12243),
    beschreibung: 'Abfluss des Wallersees. Revier des Fischereivereins '
        'Seekirchen vom Wehr bis zur Marktbrücke; mit der Karte darf man auch '
        'am Bootssteg des Bootsverleihs und links vom Strandbad-Steg fischen. '
        'Nachtfischen erlaubt, kein Bootsfischen. Kein lebender Köderfisch, '
        'höchstens 3 Raubfische (Hecht, Zander, Seeforelle) pro Tag.',
    fischarten: ['hecht', 'flussbarsch', 'bachforelle', 'regenbogenforelle',
      'seeforelle', 'aesche', 'aal', 'karpfen', 'schleie', 'aitel',
      'rotauge'],
    preise: [
      Preis('Tageskarte', 22),
      Preis('2-Wochen-Karte', 42.5),
      Preis('4-Wochen-Karte', 59),
      Preis('Jahreskarte', 165),
    ],
    kartenverkauf: 'Frisch-Fisch-Ladl Kapeller, Kapellerweg 9, 5201 '
        'Seekirchen – oder online bei hejfish. Gastfischer brauchen '
        'zusätzlich die Salzburger Gastfischerkarte.',
    quelle: 'Fischereiverein Seekirchen, o-fischer.at (über Suchergebnisse)',
    stand: 'Recherche Oktober 2026',
    hinweis: 'Preise aus der Recherche, das Jahr war nicht eindeutig – bitte '
        'vor dem Kauf prüfen.',
    lizenzUrl: 'http://fischereiverein-seekirchen.at/lizenzen/',
  ),
  Gewaesser(
    id: 'fischach-ssfv',
    name: 'Fischach (SSFV, Tuffern – Maria Sorg)',
    typ: GewaesserTyp.fluss,
    land: Bundesland.sbg,
    ort: 'Eugendorf – Bergheim',
    position: LatLng(47.87406, 13.11874),
    beschreibung: 'Seit 2025 SSFV-Revier 19: vom Wehr Tuffern bei Hallwang bis '
        'zum Kloster Maria Sorg. Natürliches Fließgewässer mit gutem '
        'Bachforellen-Bestand, für Fliegen- und Spinnfischer. Fischen nur vom '
        '1.3. bis 30.9., höchstens 2 Fische pro Tag und 160 pro Jahr.',
    fischarten: ['bachforelle', 'regenbogenforelle', 'aesche', 'aitel',
      'koppe'],
    preise: [
      Preis('Gast-Tageskarte', 35),
      Preis('Saisonkarte', 250),
    ],
    kartenverkauf: 'Salzburger Sportfischerei-Verein (SSFV) – Karten über '
        'die SSFV-Website. Saisonkarten gelten bis 31.12.2026 auch im '
        'SSFV-Revier Salzach Salzburg.',
    quelle: 'ssfv.at (Kartenpreise 2026)',
    stand: '2026',
    lizenzUrl: 'https://www.ssfv.at/kartenpreise-2026/',
  ),
  Gewaesser(
    id: 'fuschlsee',
    name: 'Fuschlsee',
    typ: GewaesserTyp.see,
    land: Bundesland.sbg,
    ort: 'Fuschl am See',
    position: LatLng(47.80292, 13.28068),
    beschreibung: 'Sehr klarer See im Salzkammergut, gut für Salmoniden.',
    fischarten: ['seeforelle', 'seesaibling', 'reinanke', 'hecht',
      'flussbarsch'],
    preise: [Preis('Tageskarte', 23)],
    kartenverkauf: 'Siehe fischen.fischereiverband.at',
    quelle: 'Salzburger Fischereiverband',
    stand: 'Saison 2023 (5:00 – 21:00 Uhr)',
    hinweis: 'Preis von 2023 – kann sich geändert haben.',
    lizenzUrl: 'https://fischen.fischereiverband.at/node/73',
  ),
];

/// Was man in den Bundesländern zum Fischen braucht.
class Fischerkarte {
  const Fischerkarte(this.land, this.punkte);

  final Bundesland land;
  final List<String> punkte;
}

const _immer = 'Immer zwei Dinge: eine amtliche Fischerkarte (oder '
    'Gastkarte) UND eine Erlaubnis (Lizenz/Tageskarte) für das Gewässer.';

const fischerkarten = <Fischerkarte>[
  Fischerkarte(Bundesland.bayern, [
    'Immer zwei Dinge: einen Fischereischein UND einen Erlaubnisschein '
        '(Tageskarte/Lizenz) für das Gewässer.',
    'Mit Prüfung: staatliche Fischerprüfung, dann Fischereischein bei der '
        'Gemeinde. Jugendfischereischein ab 10 Jahren.',
    'Gäste aus dem Ausland: Bei der Gemeinde (untere Fischereibehörde) nach '
        'einem befristeten Fischereischein fragen – eigene Fischerkarte und '
        'Prüfungsnachweis mitnehmen.',
    'Schonzeiten: AVBayFiG (gesetze-bayern.de); Bezirk und Erlaubnisschein '
        'können strenger sein.',
    'Alle Angaben ohne Gewähr – vor der Reise prüfen.',
  ]),
  Fischerkarte(Bundesland.suedtirol, [
    'Immer zwei Dinge: eine amtliche Fischereilizenz (bzw. die des '
        'Heimatlands) UND eine Tages- oder Wochenkarte des Reviers.',
    'Karten gibt es bei den Fischereivereinen, im Tourismusbüro und oft online.',
    'Die Marmorierte Forelle ist ganzjährig geschützt.',
    'Regeln (Fangzahl, Köder, Schonzeit) stehen auf der Revierkarte und '
        'gehen vor.',
    'Alle Angaben ohne Gewähr – vor der Reise prüfen.',
  ]),
  Fischerkarte(Bundesland.trentino, [
    'Licenza di pesca (Provinz Trient) bzw. Fischereischein des '
        'Heimatlands UND ein Tagesschein (permesso) des Vereins.',
    'Tagesscheine bei den Fischereivereinen (Associazioni pescatori), oft '
        'auch im Tourismusbüro.',
    'Die Marmorierte Forelle ist geschützt.',
    'Schonzeiten nach dem Calendario ittico der Provinz – auf dem '
        'Tagesschein stehen die Regeln des Reviers.',
    'Alle Angaben ohne Gewähr – vor der Reise prüfen.',
  ]),
  Fischerkarte(Bundesland.slowenien, [
    'Gäste brauchen keine Prüfung: Man kauft eine Tageskarte '
        '(ribolovna dovolilnica) für das Revier.',
    'Karten bei den Fischereivereinen (ribiške družine), beim Fischerei-'
        'institut (Zavod za ribištvo Slovenije), oft online oder im '
        'Tourismusbüro.',
    'Regeln (Fangzahl, Köder, Mindestmaß, oft nur Fliege oder C&R) stehen '
        'auf der Karte und gehen vor. Die Marmorierte Forelle ist streng '
        'geregelt.',
    'Schonzeiten und Mindestmaße in der App: noch nicht geprüft – bitte '
        'prüfen.',
    'Alle Angaben ohne Gewähr – vor der Reise prüfen.',
  ]),
  Fischerkarte(Bundesland.tschechien, [
    'Immer zwei Dinge: einen Fischereischein (rybářský lístek, bei der '
        'Gemeinde) UND eine Erlaubnis (povolenka) für das Revier.',
    'Povolenky gibt es beim Tschechischen (ČRS) bzw. Mährischen '
        'Anglerverband (MRS), bei Ortsgruppen und Angelgeschäften – für '
        'Gäste auch als Kurzzeit-Karte.',
    'Mindestmaße und Schonzeiten in der App nach Vyhláška 197/2004, aber '
        'noch nicht amtlich geprüft – Revierordnung beachten.',
    'Fangbuch (Záznam o docházce a úlovcích) gehört zur Povolenka und muss '
        'ausgefüllt werden.',
    'Alle Angaben ohne Gewähr – vor der Reise prüfen.',
  ]),
  Fischerkarte(Bundesland.kroatien, [
    'Süßwasser: Erlaubnis für das Sportfischen (dozvola) beim Sportfischer-'
        'verband des Gebiets bzw. Vereins kaufen, oft auch als Tageskarte.',
    'Meer: Eigene Lizenz für das Freizeitfischen im Meer (online beim '
        'Landwirtschaftsministerium) – gilt nicht im Süßwasser.',
    'Regeln (Mindestmaß, Schonzeit, Fangzahl) stehen auf der Erlaubnis und '
        'gehen vor. Schonzeiten in der App: noch nicht geprüft – bitte '
        'prüfen.',
    'Alle Angaben ohne Gewähr – vor der Reise prüfen.',
  ]),
  Fischerkarte(Bundesland.wien, [
    _immer,
    'Mit Prüfung: Wiener Fischerkarte.',
    'Ohne Prüfung: Gastkarte ca. € 4,72, gültig 3 Wochen, ab 14 Jahren.',
  ]),
  Fischerkarte(Bundesland.noe, [
    _immer,
    'Mit Prüfung: NÖ Fischerkarte.',
    'Ohne Prüfung: Fischergastkarte ca. € 16, gültig 30 Tage, ab 10 Jahren.',
  ]),
  Fischerkarte(Bundesland.bgld, [
    _immer,
    'Mit Prüfung: Burgenländische Fischerkarte.',
    'Ohne Prüfung: Als Gast bis zu 14 Tage mit Gastfischerkarte.',
  ]),
  Fischerkarte(Bundesland.ooe, [
    _immer,
    'Jahresfischerkarte: ab 12 Jahren, Fischerkurs (mind. 10 Stunden, auch '
        'online) und Prüfung. Kurs inkl. Prüfung ca. € 135.',
    'Jahresfischerkarten-Abgabe: € 32 pro Jahr.',
    'Ohne Prüfung: Gastfischerkarte € 20, gültig 3 Wochen, höchstens 2× pro '
        'Jahr.',
  ]),
  Fischerkarte(Bundesland.sbg, [
    _immer,
    'Mit Prüfung: Salzburger Jahresfischerkarte.',
    'Ohne Prüfung: Gastfischerkarte – € 10 (1 Tag), € 25 (7 Tage), '
        '€ 34 (14 Tage).',
  ]),
  Fischerkarte(Bundesland.stmk, [
    _immer,
    'Mit Prüfung: Steirische Fischerkarte.',
    'Ohne Prüfung: Fischergastkarte, gültig 4 Wochen in einem Bezirk – '
        'Preis bitte beim Verband prüfen.',
  ]),
  Fischerkarte(Bundesland.ktn, [
    _immer,
    'Mit Prüfung: Kärntner Fischerkarte.',
    'Ohne Prüfung: Fischergastkarte für ganz Kärnten, 1 Woche oder 4 Wochen.',
  ]),
  Fischerkarte(Bundesland.tirol, [
    _immer,
    'Mit Prüfung: Tiroler Fischerkarte.',
    'Ohne Prüfung: Fischergastkarte – Details beim Tiroler Fischereiverband.',
  ]),
  Fischerkarte(Bundesland.vbg, [
    _immer,
    'Mit Prüfung: Vorarlberger Fischerkarte.',
    'Ohne Prüfung: Gast-Erlaubnis für höchstens 2 Wochen.',
  ]),
];

/// Landesfischereiverbände: erste Anlaufstelle für Lizenzen an Gewässern,
/// zu denen die App noch keine genauen Infos hat.
const landesverbaende = <Bundesland, (String, String)>{
  Bundesland.wien: ('Wiener Fischereiausschuss', 'https://www.fischereiausschuss.at/'),
  Bundesland.noe: ('NÖ Landesfischereiverband', 'https://www.noe-lfv.at/'),
  Bundesland.bgld: ('Burgenländischer Fischereiverband', 'https://www.fischereiverband-burgenland.at/'),
  Bundesland.ooe: ('Oö. Landesfischereiverband', 'https://www.lfvooe.at/'),
  Bundesland.sbg: ('Salzburger Fischereiverband', 'https://www.fischereiverband.at/'),
  Bundesland.stmk: ('Steirischer Fischereiverband', 'https://www.fischereiverband.at/stmk/'),
  Bundesland.ktn: ('Kärntner Landesfischereiverband', 'https://www.kaerntner-fischerei.at/'),
  Bundesland.tirol: ('Tiroler Fischereiverband', 'https://www.tiroler-fischereiverband.at/'),
  Bundesland.vbg: ('Vorarlberger Fischereiverband', 'https://www.vlfv.at/'),
};

/// Zuordnung der geprüften Gewässer zu Bezirk und gleichnamigen
/// OpenStreetMap-Einträgen (die dann ausgeblendet werden).
typedef Zuordnung = ({
  String bezirk,
  List<String> osmNamen,
  List<String> gemeinden,
});

const zuordnung = <String, Zuordnung>{
  'inn-braunau': (bezirk: 'Braunau', osmNamen: ['Inn'], gemeinden: ['Braunau am Inn']),
  'mattig-schalchen': (bezirk: 'Braunau', osmNamen: ['Mattig'], gemeinden: ['Schalchen', 'Mattighofen']),
  'schwemmbach': (bezirk: 'Braunau', osmNamen: ['Schwemmbach', 'Scheiterbach'], gemeinden: ['Uttendorf']),
  'enknach': (bezirk: 'Braunau', osmNamen: ['Enknach'], gemeinden: ['Braunau am Inn']),
  'enknach-teiche': (bezirk: 'Braunau', osmNamen: [], gemeinden: ['Braunau am Inn']),
  'baggersee-pfaffstaett': (bezirk: 'Braunau', osmNamen: ['Baggersee Pfaffstätt'], gemeinden: ['Pfaffstätt']),
  'kuehbach-moserweiher': (bezirk: 'Braunau', osmNamen: ['Kühbach', 'Moserweiher'], gemeinden: ['Schalchen']),
  'holzoestersee': (bezirk: 'Braunau', osmNamen: ['Holzöstersee', 'Holzöster See'], gemeinden: ['Franking']),
  'muehlheimer-ache': (bezirk: 'Braunau', osmNamen: ['Mühlheimer Ache', 'Waldzeller Ache'], gemeinden: ['Altheim']),
  'antiesen': (bezirk: 'Ried', osmNamen: ['Antiesen'], gemeinden: []),
  'inn-schaerding': (bezirk: 'Schärding', osmNamen: ['Inn'], gemeinden: ['Schärding']),
  'salzach-ooe': (bezirk: 'Braunau', osmNamen: ['Salzach'], gemeinden: ['Ostermiething', 'Hochburg-Ach']),
  'hoellerersee': (bezirk: 'Braunau', osmNamen: ['Höllerersee', 'Höllerer See'], gemeinden: []),
  'ibmer-moor': (bezirk: 'Braunau', osmNamen: ['Heratinger See', 'Ibmer See'], gemeinden: ['Eggelsberg', 'Franking']),
  'mattig': (bezirk: 'Braunau', osmNamen: ['Mattig'], gemeinden: ['Braunau am Inn', 'Mattighofen']),
  'mondsee': (bezirk: 'Vöcklabruck', osmNamen: ['Mondsee'], gemeinden: ['Mondsee']),
  'attersee': (bezirk: 'Vöcklabruck', osmNamen: ['Attersee'], gemeinden: ['Seewalchen am Attersee', 'Unterach am Attersee']),
  'obertrumer-see': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Obertrumer See'], gemeinden: ['Obertrum am See']),
  'mattsee': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Mattsee', 'Niedertrumer See'], gemeinden: ['Mattsee']),
  'grabensee': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Grabensee'], gemeinden: ['Perwang am Grabensee']),
  'wallersee': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Wallersee'], gemeinden: ['Seekirchen am Wallersee']),
  'fischach-seekirchen': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Fischach'], gemeinden: ['Seekirchen am Wallersee']),
  'fischach-ssfv': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Fischach'], gemeinden: ['Eugendorf', 'Bergheim', 'Elixhausen']),
  'fuschlsee': (bezirk: 'Salzburg-Umgebung', osmNamen: ['Fuschlsee'], gemeinden: ['Fuschl am See']),
};
