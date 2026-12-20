import 'dart:convert';
import 'dart:typed_data';

import 'package:austro_angler/data/fische.dart';
import 'package:austro_angler/data/gewicht.dart';
import 'package:austro_angler/services/csv_export.dart';
import 'package:austro_angler/services/beisszeit.dart';
import 'package:austro_angler/services/wetter.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:austro_angler/services/wettfischen.dart';
import 'package:austro_angler/data/fragen.dart';
import 'package:austro_angler/data/faq.dart';
import 'package:austro_angler/data/koeder.dart';
import 'package:austro_angler/data/texte.dart';
import 'package:austro_angler/data/gewaesser.dart';
import 'package:austro_angler/main.dart';
import 'package:austro_angler/i18n/en.dart';
import 'package:austro_angler/i18n/sprache.dart';
import 'package:austro_angler/i18n/uebersetzungen.dart';
import 'package:austro_angler/models/bundesland.dart';
import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/models/fisch.dart';
import 'package:austro_angler/screens/kalender_screen.dart';
import 'package:austro_angler/screens/regeln_screen.dart';
import 'package:austro_angler/services/live_angeln.dart';
import 'package:austro_angler/services/ki.dart';
import 'package:austro_angler/services/karriere.dart';
import 'package:austro_angler/services/angelplaner.dart';
import 'package:austro_angler/services/abzeichen.dart';
import 'package:austro_angler/screens/karriere_screen.dart';
import 'package:austro_angler/screens/austro_ai_admin_screen.dart';
import 'package:austro_angler/screens/petri_screen.dart';
import 'package:austro_angler/screens/live_angeln_screen.dart';
import 'package:austro_angler/screens/fangbuch_screen.dart';
import 'package:austro_angler/screens/inhalte_admin_screen.dart';
import 'package:austro_angler/services/alle_gewaesser.dart';
import 'package:austro_angler/services/konto.dart';
import 'package:austro_angler/services/speicher.dart';
import 'package:austro_angler/services/wochen_challenges.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Alle Versionen freigegeben, damit jeder Bildschirm testbar ist.
  setUp(() => fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'})));

  group('Schonzeit', () {
    const ueberJahreswechsel = Regel(von: Tag(16, 9), bis: Tag(15, 3));
    const imSommer = Regel(von: Tag(1, 6), bis: Tag(30, 6));

    test('über den Jahreswechsel', () {
      expect(ueberJahreswechsel.istGeschont(DateTime(2026, 12, 24)), isTrue);
      expect(ueberJahreswechsel.istGeschont(DateTime(2026, 3, 15)), isTrue);
      expect(ueberJahreswechsel.istGeschont(DateTime(2026, 3, 16)), isFalse);
      expect(ueberJahreswechsel.istGeschont(DateTime(2026, 9, 15)), isFalse);
    });

    test('innerhalb eines Jahres', () {
      expect(imSommer.istGeschont(DateTime(2026, 6, 1)), isTrue);
      expect(imSommer.istGeschont(DateTime(2026, 7, 1)), isFalse);
    });

    test('ohne Daten und ganzjährig', () {
      expect(const Regel.unbekannt().istGeschont(DateTime(2026)), isNull);
      expect(const Regel.ganzjaehrig().istGeschont(DateTime(2026)), isTrue);
      expect(const Regel().istGeschont(DateTime(2026)), isFalse);
    });

    test('Kalender-Monate', () {
      expect(monatStatus(imSommer, 6), MonatStatus.geschont);
      expect(monatStatus(imSommer, 7), MonatStatus.offen);
      expect(monatStatus(ueberJahreswechsel, 3), MonatStatus.teilweise);
      expect(monatStatus(const Regel.unbekannt(), 1), MonatStatus.unbekannt);
    });
  });

  test('Daten sind stimmig', () {
    final ids = fische.map((f) => f.id).toSet();
    expect(ids.length, fische.length, reason: 'Fisch-IDs doppelt');
    for (final f in fische) {
      // OÖ und Salzburg sind Pflicht, fehlende Länder gelten als "unbekannt".
      expect(f.regeln.keys,
          containsAll([Bundesland.ooe, Bundesland.sbg]), reason: f.name);
    }
    final gIds = gewaesserListe.map((g) => g.id).toSet();
    expect(gIds.length, gewaesserListe.length, reason: 'Gewässer-IDs doppelt');
    for (final g in gewaesserListe) {
      for (final id in g.fischarten) {
        expect(ids, contains(id), reason: '${g.name}: $id');
      }
    }
    for (final g in gewaesserListe) {
      expect(zuordnung, contains(g.id), reason: 'Bezirk fehlt: ${g.name}');
    }
    for (final land in Bundesland.values) {
      expect(fischerkarten.where((k) => k.land == land), hasLength(1),
          reason: 'Fischerkarte ${land.name}');
    }
    for (final q in pruefungsfragen) {
      expect(q.antworten.toSet().length, 4, reason: q.text);
    }
  });

  test('Fang lokal speichern und laden', () {
    final f = Fang(
      id: '1',
      fischId: 'hecht',
      datum: DateTime(2026, 6, 1),
      laengeCm: 72,
      gewichtG: 2500,
      bundesland: 'Salzburg',
    );
    final zurueck = Fang.fromJson(f.toJson());
    expect(zurueck.fischId, 'hecht');
    expect(zurueck.laengeCm, 72);
    expect(zurueck.bundesland, 'Salzburg');
  });

  test('@Namen', () {
    expect(Konto.handle(' @HechtJaeger99 '), 'hechtjaeger99');
    expect(Konto.nameProblem('@max_1'), isNull);
    expect(Konto.nameProblem('ab'), isNotNull);
    expect(Konto.nameProblem('Jäger'), isNotNull);
    expect(Konto.nameProblem('mit leer'), isNotNull);
  });

  test('Kalenderwoche und Countdown über die Sommerzeit', () {
    expect(kalenderwoche(DateTime(2026, 3, 26)), 13);
    expect(kalenderwoche(DateTime(2026, 4, 2)), 14);
    expect(kalenderwoche(DateTime(2026, 10, 8)), 41);
    expect(kalenderwoche(DateTime(2026, 10, 22)), 43);
    expect(kalenderwoche(DateTime(2026, 12, 31)), 53);
    expect(kalenderwoche(DateTime(2027, 1, 1)), 53);
    expect(wochenjahr(DateTime(2027, 1, 1)), 2026);
    expect(kalenderwoche(DateTime(2025, 12, 31)), 1);
    expect(wochenjahr(DateTime(2025, 12, 31)), 2026);
    const regel = Regel(von: Tag(1, 1), bis: Tag(31, 3));
    expect(regel.tageBisOffen(DateTime(2026, 3, 1)), 31);
    expect(const Tag(29, 2).imJahr(2027), DateTime(2027, 2, 28));
    expect(const Tag(29, 2).imJahr(2028), DateTime(2028, 2, 29));
  });

  test('Gewicht schätzen', () {
    final hecht = gewichtSchaetzen('hecht', 78)!;
    expect(hecht, inInclusiveRange(2800, 4200));
    expect(gewichtSchaetzen('bachforelle', 34), inInclusiveRange(350, 500));
    expect(gewichtSchaetzen('karpfen', 62), inInclusiveRange(3800, 5500));
    expect(gewichtSchaetzen('wels', 150), inInclusiveRange(20000, 32000));
    expect(gewichtSchaetzen('hecht', 0), isNull);
    expect(gewichtGenau('koppe'), isFalse);
  });

  test('Fangbuch als CSV', () {
    final csv = fangbuchCsv([
      Fang(
        id: 'a',
        fischId: 'hecht',
        datum: DateTime(2026, 5, 3, 7, 5),
        laengeCm: 78.5,
        gewichtG: 3900,
        gewaesser: 'Inn; bei Braunau',
        bundesland: 'Oberösterreich',
        koeder: 'Gummi "Shad"',
        notiz: '',
        zurueckgesetzt: true,
      ),
    ]);
    final zeilen = csv.substring(1).trim().split('\r\n');
    expect(zeilen, hasLength(2));
    expect(
        zeilen[1],
        startsWith('03.05.2026;07:05;Hecht;78,5;3900;'
            '"Inn; bei Braunau";Oberösterreich;"Gummi ""Shad""";ja'));
  });

  test('Wettfischen-Stand', () {
    Fang f(String fisch, double cm, DateTime d) => Fang(
        id: '$fisch$cm', fischId: fisch, datum: d, laengeCm: cm,
        gewaesser: '', bundesland: '', koeder: '', notiz: '',
        zurueckgesetzt: false);
    final von = DateTime(2026, 6, 1), bis = DateTime(2026, 6, 3);
    final faenge = [
      f('hecht', 70, DateTime(2026, 6, 1, 8)),
      f('zander', 50, DateTime(2026, 6, 2, 20)),
      f('hecht', 90, DateTime(2026, 6, 3, 0, 1)), // zu spät
      f('hecht', 95, DateTime(2026, 5, 31, 23)), // zu früh
    ];
    final alle = standImZeitraum(von, bis, '', faenge);
    expect(alle['faenge'], 2);
    expect(alle['groesster'], 70.0);
    expect(alle['arten'], 2);
    expect(alle['besterFisch'], 'hecht');
    expect(standImZeitraum(von, bis, 'zander', faenge)['groesster'], 50.0);
    final t = sortiert([
      Teilnehmer('a', {'name': 'a', 'faenge': 1, 'groesster': 60.0}),
      Teilnehmer('b', {'name': 'b', 'faenge': 3, 'groesster': 80.0}),
    ], Wertung.laenge);
    expect(t.first.uid, 'b');
  });

  test('Fern-Konfig lesen und anwenden', () {
    final d = FernDaten.aus({
      'aus': ['darf_ich', 42],
      'banner': {'id': 'b1', 'text': ' Wetter gestört ', 'art': 'warnung'},
      'gewaesser': {
        'inn-braunau': {'lat': 48.26, 'lon': 13.04},
        'kaputt': {'lat': 'x'},
      },
      'schonzeiten': {
        'hecht': {
          'Oberösterreich': {'von': '1.2.', 'bis': '31.3', 'mass': 55},
          'Nirgendwo': {'von': '1.1.', 'bis': '2.1.'},
        },
        'zander': {'Oberösterreich': {'von': '1.2.'}},
      },
    });
    expect(d.aus, {'darf_ich'});
    expect(d.banner?.text, 'Wetter gestört');
    expect(d.banner?.warnung, isTrue);
    expect(d.gewaesser.keys, ['inn-braunau']);
    expect(d.schonzeiten.keys, ['hecht']);
    fernKonfig.uebernehmen(d);
    expect(funktionAn('darf_ich'), isFalse);
    expect(funktionAn('wetter'), isTrue);
    final hecht = fische.firstWhere((f) => f.id == 'hecht');
    expect(hecht.regel(Bundesland.ooe).mindestmassCm, 55);
    expect(hecht.regel(Bundesland.ooe).istGeschont(DateTime(2026, 3, 15)),
        isTrue);
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'}));
    expect(funktionAn('darf_ich'), isTrue);
    expect(hecht.regel(Bundesland.ooe).mindestmassCm, isNot(55));
  });

  test('Fern-Konfig: Texte, Fische, FAQ, Quiz, Köder', () {
    final ersteFaq = faqStandard.values.first.first;
    final ersteFrage = pruefungsfragen.first;
    final d = FernDaten.aus({
      'texte': {'premium.hinweis': ' Neuer Preis ', 'kaputt': 42},
      'fische': {
        'hecht': {'merkmale': 'Neu', 'gibtsnicht': 'x', 'koeder': ''},
        'zander': 'kein Map',
      },
      'faq': [
        {'thema': '🆕 Test', 'frage': 'Neu?', 'antwort': 'Ja'},
        {'ersetzt': ersteFaq.frage, 'aus': true},
        {'frage': 'ohne Antwort'},
        'kein Map',
      ],
      'quiz': [
        {
          'text': 'Gute Frage?',
          'antworten': ['a', 'b', 'c', 'd'],
        },
        {'text': 'doppelt', 'antworten': ['a', 'a', 'b', 'c']},
        {'text': 'zu wenig', 'antworten': ['a', 'b']},
        {'ersetzt': ersteFrage.text, 'aus': true},
      ],
      'koeder': {
        'hecht': ['1', '2', '3', '4'],
        'zander': ['nur', 'drei', 'Tipps'],
        'wels': ['1', '', '3', '4'],
      },
    });
    expect(d.texte, {'premium.hinweis': 'Neuer Preis'});
    expect(d.fische, {
      'hecht': {'merkmale': 'Neu'},
    });
    expect(d.faq, hasLength(2));
    expect(d.quiz, hasLength(2));
    expect(d.koeder.keys, ['hecht']);

    fernKonfig.uebernehmen(d);
    addTearDown(() => fernKonfig.uebernehmen(FernDaten()));
    final hecht = fische.firstWhere((f) => f.id == 'hecht');
    expect(hecht.merkmale, 'Neu');
    expect(hecht.standardText('merkmale'), isNot('Neu'));
    expect(fernText('premium.hinweis'), 'Neuer Preis');
    expect(fernText('neu.titel'), fernTexteStandard['neu.titel']!.text);
    expect(koederTippsFuer('hecht'), ['1', '2', '3', '4']);
    expect(koederTippsFuer('zander'), koederTipps['zander']);

    final faq = aktuelleFaq();
    expect(faq['🆕 Test']!.single.frage, 'Neu?');
    expect(faq.values.expand((l) => l).map((f) => f.frage),
        isNot(contains(ersteFaq.frage)));

    final fragen = aktuelleFragen();
    expect(fragen.length, pruefungsfragen.length); // -1 ausgeblendet, +1 neu
    expect(fragen.map((f) => f.text), contains('Gute Frage?'));
    expect(fragen.map((f) => f.text), isNot(contains(ersteFrage.text)));

    fernKonfig.uebernehmen(FernDaten());
    expect(hecht.merkmale, hecht.standardText('merkmale'));
    expect(aktuelleFragen(), hasLength(pruefungsfragen.length));
  });

  test('Fern-Konfig: Ersetzen behält die Stelle', () {
    final alt = pruefungsfragen[3];
    final fragen = aktuelleFragen([
      (
        frage: const Frage('Test', 'Ersatz?', ['a', 'b', 'c', 'd'], ''),
        ersetzt: alt.text,
        aus: false,
      ),
    ]);
    expect(fragen[3].text, 'Ersatz?');
    final faqAlt = faqStandard.values.first[1];
    final faq = aktuelleFaq([
      (
        thema: '',
        frage: 'Ersatz?',
        antwort: 'Ja',
        ersetzt: faqAlt.frage,
        aus: false,
      ),
    ]);
    expect(faq[faqStandard.keys.first]![1].frage, 'Ersatz?');
  });

  testWidgets('Admin: Inhalte-Editor öffnet alle Seiten', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: InhalteAdminScreen()));
    for (final titel in [
      'Bildschirmtexte',
      'Fischinfos',
      'Köder-Tipps nach Jahreszeit',
      'FAQ',
      'Prüfungsfragen',
    ]) {
      await tester.tap(find.text(titel));
      await tester.pumpAndSettle();
      // Ersten Eintrag öffnen: das Formular muss erscheinen.
      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();
      expect(find.text('Speichern'), findsOneWidget, reason: titel);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  test('Beißindex', () {
    final tag = DateTime(2026, 6, 10);
    final stunden = [
      for (var h = 0; h < 24; h++)
        Stunde(DateTime(2026, 6, 10, h), 1016 - (h >= 6 ? (h - 6) * 0.4 : 0),
            18, 70, 10),
    ];
    final i = beissindex(stunden, tag,
        aufgang: DateTime(2026, 6, 10, 5, 10),
        untergang: DateTime(2026, 6, 10, 21, 0))!;
    expect(i.wert, inInclusiveRange(55, 100));
    expect(i.gruende, contains('Luftdruck fällt leicht'));
    expect(i.fenster, isNotEmpty);
    // Die besten Zeiten liegen in der Dämmerung, nicht zu Mittag.
    expect(i.fenster.any((f) => f.$1 <= 6), isTrue);
    expect(i.fenster.any((f) => f.$1 <= 12 && f.$2 > 13), isFalse);
    expect(beissindex(const [], tag), isNull);
  });

  test('Mondphase', () {
    // Vollmond am 3.1.2026, Neumond am 18.1.2026.
    expect(mondText(mondphase(DateTime.utc(2026, 1, 3, 12))).$2, 'Vollmond');
    expect(mondText(mondphase(DateTime.utc(2026, 1, 18, 20))).$2, 'Neumond');
  });

  testWidgets('App startet ohne Firebase und alle Tabs öffnen',
      (tester) async {
    SharedPreferences.setMockInitialValues({'sprache': 'de', 'einfuehrung': true, 'wasIstNeu': 99});
    final speicher = await Speicher.oeffnen();
    await tester.runAsync(alleGewaesser.laden);
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    expect(find.text('Heute'), findsWidgets);
    await tester.tap(find.text('Gewässer').last);
    await tester.pumpAndSettle();
    expect(find.text('Wo darf ich fischen?'), findsOneWidget);
    expect(alleGewaesser.geladen, isTrue);
    expect(find.textContaining(RegExp(r'^\d+ Gewässer$')), findsOneWidget);
    await tester.scrollUntilVisible(find.text('✅ Inn bei Braunau'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('✅ Inn bei Braunau'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 5000));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextField &&
            (w.decoration?.hintText?.startsWith('Gewässer') ?? false)),
        'Enknach');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('✅ Enknach (Bach)'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('✅ Enknach (Bach)'), findsOneWidget);

    for (final tab in ['Heute', 'Fangbuch', 'Feed', 'Mehr']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(find.text('FAQ – Fragen & Antworten'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('FAQ – Fragen & Antworten'), findsOneWidget);
    await tester.ensureVisible(find.text('FAQ – Fragen & Antworten'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FAQ – Fragen & Antworten'));
    await tester.pumpAndSettle();
    expect(find.text('Was ist Austro Angler?'), findsOneWidget);
  });

  test('Live-Angeln: Sitzung zählt, rechnet und überlebt JSON', () {
    final start = DateTime(2026, 6, 1, 6);
    final s = Sitzung(start: start, gewaesser: 'Wörthersee', koeder: 'Wurm');
    s.eintraege.addAll([
      (zeit: start.add(const Duration(minutes: 10)), art: Ereignis.biss, text: 'Wurm', mit: false),
      (zeit: start.add(const Duration(minutes: 20)), art: Ereignis.koeder, text: 'Spinner', mit: false),
      (zeit: start.add(const Duration(minutes: 30)), art: Ereignis.fang, text: 'Spinner', mit: false),
      (zeit: start.add(const Duration(minutes: 40)), art: Ereignis.notiz, text: 'Wind', mit: false),
    ]);
    final ende = start.add(const Duration(hours: 2));
    expect(s.zaehle(Ereignis.biss), 1);
    expect(s.bisseProStunde(ende), 1.0);
    expect(s.besterKoeder(), 'Spinner');
    final kopie = Sitzung.fromJson(
        Map<String, dynamic>.from(s.toJson()..['eintraege'] =
            [for (final e in s.toJson()['eintraege'] as List) Map<String, dynamic>.from(e as Map)]))!;
    expect(kopie.gewaesser, 'Wörthersee');
    expect(kopie.eintraege.length, 4);
    expect(kopie.eintraege[2].art, Ereignis.fang);

    // Tageslimit: nur mitgenommene Fische zählen.
    final mitLimit = Sitzung(start: start, gewaesser: 'Inn', koeder: '', limit: 2)
      ..eintraege.addAll([
        (zeit: start, art: Ereignis.fang, text: '', mit: true),
        (zeit: start, art: Ereignis.fang, text: '', mit: false),
      ]);
    expect(mitLimit.mitgenommen, 1);
    expect(mitLimit.limitErreicht, isFalse);
    mitLimit.eintraege.add((zeit: start, art: Ereignis.fang, text: '', mit: true));
    expect(mitLimit.limitErreicht, isTrue);
    final json = Sitzung.fromJson(jsonDecode(jsonEncode(mitLimit.toJson())) as Map<String, dynamic>)!;
    expect(json.limit, 2);
    expect(json.mitgenommen, 2);
  });

  test('Regeln heute: Status passt zu den Regeln', () {
    final hecht = fische.firstWhere((f) => f.id == 'hecht');
    for (final land in Bundesland.values) {
      for (final tag in [DateTime(2026, 3, 15), DateTime(2026, 8, 1)]) {
        final st = RegelStatus.von(hecht, land, tag);
        final r = hecht.regel(land);
        if (r.ganzjaehrigGeschont) {
          expect(st, RegelStatus.ganzjaehrig);
        } else {
          expect(st == RegelStatus.geschont, r.istGeschont(tag) == true);
        }
      }
    }
    final geschuetzt = fische.where((f) => f.geschuetzt);
    for (final f in geschuetzt) {
      expect(RegelStatus.von(f, Bundesland.values.first, DateTime(2026, 8, 1)),
          RegelStatus.geschuetzt);
    }
  });

  test('Austro AI: Kontext enthält Tag, Regeln und Fangbuch', () {
    final k = kiKontext(
      jetzt: DateTime(2026, 11, 7, 18, 5),
      land: Bundesland.values.firstWhere((b) => b.name == 'Oberösterreich'),
      heimat: 'Braunau am Inn',
      lieblinge: const ['hecht'],
      faenge: [
        Fang(id: 'a', fischId: 'hecht', datum: DateTime(2026, 11, 6),
            laengeCm: 78, gewaesser: 'Inn', bundesland: 'Oberösterreich',
            koeder: 'Gummifisch'),
      ],
    );
    expect(k, contains('Samstag, 7.11.2026, 18:05 Uhr'));
    expect(k, contains('Bundesland: Oberösterreich'));
    expect(k, contains('Lieblingsfische: Hecht'));
    expect(k, contains('Beste Köder: Gummifisch (1)'));
    expect(k, contains('Hecht: offen · 1.2. – 30.4. · 60 cm'));
    expect(k.length, lessThan(20000));

    final viele = kiKontext(
      jetzt: DateTime(2026, 11, 7, 18, 5),
      land: Bundesland.values.first,
      faenge: [
        for (var i = 0; i < 4; i++)
          Fang(id: '$i', fischId: 'zander', datum: DateTime(2026, 10, 1 + i, 19),
              laengeCm: 50.0 + i * 10, gewaesser: 'Inn', koeder: 'Gummifisch'),
      ],
    );
    expect(viele, contains('- Zander: 4 Fänge; Ø 65 cm, max 80 cm; meist Abend (18–22); '
        'Monate: Okt (4); Köder: Gummifisch (4); Gewässer: Inn (4)'));
  });

  test('Austro AI: Foto-Ergebnis und Bildformat', () {
    final e = FotoErgebnis.ausJson({
      'erkannt': true,
      'fisch_id': 'zander',
      'sicherheit': 'mittel',
      'merkmale': ['Glasaugen', ''],
      'alternativen': [
        {'fisch_id': 'flussbarsch', 'grund': 'Stachelige Rückenflosse'},
        {'fisch_id': 'delfin', 'grund': 'gibt es nicht'},
      ],
    });
    expect(e.erkannt, isTrue);
    expect(e.sicherheitText, 'ziemlich sicher');
    expect(e.merkmale, ['Glasaugen']);
    expect(e.alternativen.length, 1);
    expect(FotoErgebnis.ausJson({'erkannt': true, 'fisch_id': 'delfin'}).erkannt,
        isFalse);
    expect(bildTyp(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0])), 'image/jpeg');
    expect(bildTyp(Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0])),
        'image/png');
    expect(bildTyp(Uint8List.fromList([1, 2, 3, 4, 5])), isNull);
  });

  testWidgets('Austro AI: Frage, Antwort und Tageslimit', (tester) async {
    fernKonfig.uebernehmen(FernDaten(ein: const {'ki'}));
    addTearDown(() => fernKonfig.uebernehmen(FernDaten()));
    final gesendet = <Map<String, dynamic>>[];
    var limit = false;
    PetriKi.testServer = (body) async {
      gesendet.add(body);
      if (limit) return (429, <String, dynamic>{'fehler': 'limit', 'rest': 0});
      return (200, <String, dynamic>{'antwort': 'Probier es mit **Gummifisch**.', 'rest': 19});
    };
    addTearDown(() {
      PetriKi.testServer = null;
      petriKi.neuerChat();
      petriKi.rest = null;
    });
    SharedPreferences.setMockInitialValues({'sprache': 'de', 'einfuehrung': true, 'wasIstNeu': 99});
    final speicher = await Speicher.oeffnen();
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(builder: (_) => const PetriScreen()));
    await tester.pumpAndSettle();

    // Beim ersten Mal fragt die App, ob Fragen an die KI gehen dürfen.
    await tester.tap(find.text(petriBeispiele.first));
    await tester.pumpAndSettle();
    expect(find.textContaining('Claude (Anthropic) über Google Cloud'),
        findsOneWidget);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(gesendet, isEmpty);
    await tester.tap(find.widgetWithText(ActionChip, petriBeispiele.first));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Einverstanden'));
    await tester.pumpAndSettle();
    expect(speicher.kiEinwilligung, isTrue);
    expect(find.textContaining('Gummifisch', findRichText: true), findsOneWidget);
    expect(find.text('Heute noch 19 KI-Fragen'), findsOneWidget);
    final erste = gesendet.single;
    expect(erste['modus'], 'chat');
    expect(erste['kontext'], contains('Bundesland:'));
    expect(erste['bundesland'], speicher.bundesland.name);
    expect((erste['verlauf'] as List).single['text'], petriBeispiele.first);

    limit = true;
    await tester.enterText(find.byType(TextField), 'Und morgen?');
    await tester.tap(find.byTooltip('Senden'));
    await tester.pumpAndSettle();
    expect(find.textContaining('aufgebraucht'), findsOneWidget);
    // Die Frage bleibt im Eingabefeld, der Verlauf bleibt gültig.
    expect(find.widgetWithText(TextField, 'Und morgen?'), findsOneWidget);
    expect(petriKi.verlauf.length, 2);
    expect((gesendet.last['verlauf'] as List).length, 3);

    // Kaputte Server-Antwort: klarer Hinweis statt Absturz.
    PetriKi.testServer = (_) async => (200, <String, dynamic>{'antwort': 42});
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Senden'));
    await tester.pumpAndSettle();
    expect(find.textContaining('nicht geklappt'), findsOneWidget);
    expect(petriKi.verlauf.length, 2);
    // Ohne Ergebnis: „nicht erkannt“ – mit kaputtem Ergebnis: klarer Fehler.
    final jpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0, 0]);
    expect((await petriKi.fotoBestimmen(jpg, konto: null)).erkannt, isFalse);
    PetriKi.testServer =
        (_) async => (200, <String, dynamic>{'ergebnis': 'kaputt'});
    await expectLater(
        petriKi.fotoBestimmen(jpg, konto: null), throwsA(isA<KiFehler>()));
  });

  testWidgets('Austro AI (Admin): Frage und Fehler', (tester) async {
    final gesendet = <Map<String, dynamic>>[];
    var status = 200;
    AustroAiAdminScreen.testServer = (body) async {
      gesendet.add(body);
      return (status, <String, dynamic>{'antwort': '3 neue Nutzer.'});
    };
    addTearDown(() => AustroAiAdminScreen.testServer = null);
    await tester.pumpWidget(const MaterialApp(home: AustroAiAdminScreen()));
    await tester.tap(find.text(austroAiAdminBeispiele.first));
    await tester.pumpAndSettle();
    expect(find.text('3 neue Nutzer.'), findsOneWidget);
    expect((gesendet.single['verlauf'] as List).single['rolle'], 'nutzer');

    status = 403;
    await tester.enterText(find.byType(TextField), 'Und Meldungen?');
    await tester.tap(find.byTooltip('Senden'));
    await tester.pumpAndSettle();
    expect(find.text('Nur für den Admin.'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Und Meldungen?'), findsOneWidget);
    expect((gesendet.last['verlauf'] as List).length, 3);
  });

  test('Angel-Karriere: Level, Ränge und Punkte', () {
    expect(xpFuerLevel(1), 0);
    expect(xpFuerLevel(2), 100);
    expect(levelFuer(99), 1);
    expect(levelFuer(100), 2);
    expect(levelFuer(4500), 10);
    expect(rangFuer(1).titel, 'Grünschnabel');
    expect(rangFuer(10).titel, 'Uferkenner');
    expect(rangFuer(99).titel, 'Huchen-König');
    expect(xpText(1240), '1.240');
    expect(xpText(1234567), '1.234.567');

    final faenge = [
      Fang(id: 'a', fischId: 'hecht', datum: DateTime(2026, 6, 1),
          laengeCm: 70, zurueckgesetzt: true),
      Fang(id: 'b', fischId: 'huchen', datum: DateTime(2026, 6, 2)),
    ];
    final abzeichen = alleAbzeichen.where((a) => a.erreicht(faenge)).length;
    final k = karriereBerechnen(
      faenge: faenge,
      challenges: 2,
      liveTage: 1,
      pruefungBestanden: true,
      quizRekord: 8,
    );
    // 2 Fänge, 1 gemessen, 1 zurück, 2 Arten, Huchen legendär (+50), ...
    expect(k.xp,
        20 + 5 + 5 + 60 + 50 + 50 + abzeichen * 50 + 20 + 100 + 40);
    expect(k.level, levelFuer(k.xp));
    expect(k.fortschritt, inInclusiveRange(0, 1));
    expect(karriereBerechnen(faenge: const []).level, 1);
  });

  testWidgets('Angel-Karriere: Level-up wird gefeiert und gemerkt',
      (tester) async {
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'}));
    SharedPreferences.setMockInitialValues({'sprache': 'de', 
      'einfuehrung': true,
      'wasIstNeu': 99,
      'besteQuizPunkte': 10,
      'pruefungBestanden': true,
    });
    final speicher = await Speicher.oeffnen();
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    await tester.pump();
    expect(find.text('LEVEL-UP!'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(builder: (_) => const KarriereScreen()));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Level 2 erreicht!'), findsOneWidget);
    expect(speicher.karriereGesehen, 2);
    expect(find.text('🐣 Grünschnabel'), findsOneWidget);
  });

  test('Angelplaner: 7 Tage, bester Termin', () async {
    // Am 10.11. fällt der Luftdruck, es ist bewölkt und windstill.
    planerTestWetter = (_) async => [
          for (var d = -1; d < 8; d++)
            for (var h = 0; h < 24; h++)
              Stunde(DateTime(2026, 11, 7 + d, h),
                  1015 - (d == 3 ? h * 0.4 : 0), 8, d == 3 ? 80 : 15,
                  d == 3 ? 6 : 28),
        ];
    addTearDown(() => planerTestWetter = null);
    final plan = await planen(
        [('Inn', const LatLng(48.25, 13.04)), ('See', const LatLng(47.9, 13.5))],
        ab: DateTime(2026, 11, 7, 9));
    expect(plan.length, 2);
    expect(plan.first.tage.length, 7);
    final bester = besterTermin(plan, jetzt: DateTime(2026, 11, 7, 9))!;
    expect(bester.tag.tag, DateTime(2026, 11, 10));
    expect(bester.ort.name, 'Inn');
    // Ist das Zeitfenster heute schon vorbei, zählt der Tag nicht mehr.
    final spaet = besterTermin(plan, jetzt: DateTime(2026, 11, 10, 23));
    expect(spaet!.tag.tag, isNot(DateTime(2026, 11, 10)));
  });

  testWidgets('Live-Angeln: Fang aus dem Formular zählt fürs Tageslimit',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'sprache': 'de', 'einfuehrung': true, 'wasIstNeu': 99});
    final speicher = await Speicher.oeffnen();
    liveAngeln.sitzung = Sitzung(
        start: DateTime.now().subtract(const Duration(hours: 1)),
        gewaesser: 'Inn',
        koeder: 'Wurm',
        limit: 1);
    addTearDown(() => liveAngeln.sitzung = null);
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(builder: (_) => const LiveAngelnScreen()));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('Mitgenommen: 0 von 1'), findsOneWidget);
    await tester.tap(find.text('Fang'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    final speichern = find.widgetWithText(FilledButton, 'Speichern');
    await tester.scrollUntilVisible(speichern, 300,
        scrollable: find
            .descendant(
                of: find.byType(FangFormular), matching: find.byType(Scrollable))
            .first);
    await tester.tap(speichern);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(speicher.faenge.length, 1);
    expect(liveAngeln.sitzung!.mitgenommen, 1);
    expect(find.text('Mitgenommen: 1 von 1'), findsOneWidget);
    expect(find.textContaining('Tageslimit erreicht'), findsWidgets);
  });

  test('Übersetzungen: tr und trx', () {
    sprachCode = 'en';
    expect(tr('Einstellungen'), 'Settings');
    expect(tr('Gibt es nicht'), 'Gibt es nicht');
    expect(trx('{} löschen?', [tr('Fang')]), 'Delete Catch?');
    sprachCode = 'de';
    expect(tr('Einstellungen'), 'Einstellungen');
    expect(en.length, greaterThan(700));
    sprachCode = 'it';
    expect(tr('Einstellungen'), 'Impostazioni');
    sprachCode = 'hu';
    expect(tr('Hecht'), 'Csuka');
    sprachCode = 'de';
    for (final m in uebersetzungen.values) {
      expect(m.length, greaterThan(700));
    }
    expect(spracheAufloesen(const Locale('sl'), const []).languageCode, 'sl');
    expect(spracheAufloesen(const Locale('ja'), const []).languageCode, 'en');
  });

  testWidgets('App auf Englisch', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'sprache': 'en', 'einfuehrung': true, 'wasIstNeu': 99});
    final speicher = await Speicher.oeffnen();
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    await tester.pump();
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Waters'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    sprachCode = 'de';
  });
}
