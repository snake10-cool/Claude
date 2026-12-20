import 'dart:math';

import '../konfig/werte.dart';
import '../modelle/modelle.dart';
import 'daten.dart';
import 'daten_extra.dart';

/// Testdaten für den Demo-Modus (ohne Firebase). Alles hier ist erfunden.
class Demo {
  Demo._();

  static const _namen = [
    'Mila',
    'Jonas',
    'Aylin',
    'Lukas',
    'Sofia',
    'Noah',
    'Emma',
    'Ben',
    'Lea',
    'Elias',
    'Hannah',
    'Paul',
    'Lina',
    'Felix',
    'Marie',
    'Leon',
    'Clara',
    'Tim',
    'Nora',
    'David',
    'Ida',
    'Samuel',
    'Zoe',
    'Jakob',
    'Amira',
    'Oskar',
    'Lara',
    'Max',
    'Ella',
    'Theo',
    'Julia',
    'Moritz',
  ];

  static const _apps = [
    ('Pixel Garden', 'com.demo.pixelgarden', Kategorie.spiel, 'en'),
    ('Haushaltsbuch Plus', 'com.demo.haushalt', Kategorie.finanzen, 'de'),
    ('Vokabel Boost', 'com.demo.vokabeln', Kategorie.lernen, 'de'),
    ('Step Quest', 'com.demo.stepquest', Kategorie.gesundheit, 'en'),
    ('QR Toolbox', 'com.demo.qrtool', Kategorie.werkzeug, 'en'),
    ('Kochen ohne Plan', 'com.demo.kochen', Kategorie.sonstiges, 'de'),
    ('Block Drop', 'com.demo.blockdrop', Kategorie.spiel, 'en'),
    ('Sprint Timer', 'com.demo.sprint', Kategorie.werkzeug, 'en'),
    ('Flohmarkt Finder', 'com.demo.flohmarkt', Kategorie.sozial, 'de'),
    ('Mood Notes', 'com.demo.moodnotes', Kategorie.gesundheit, 'en'),
    ('Mathe Duell', 'com.demo.matheduell', Kategorie.lernen, 'de'),
    ('Space Miner', 'com.demo.spaceminer', Kategorie.spiel, 'en'),
    ('Budget Buddy', 'com.demo.budget', Kategorie.finanzen, 'en'),
    ('Gassi Log', 'com.demo.gassi', Kategorie.sonstiges, 'de'),
    ('Chord Finder', 'com.demo.chords', Kategorie.werkzeug, 'en'),
    ('Wort Puzzle', 'com.demo.wortpuzzle', Kategorie.spiel, 'de'),
    ('Habit Hero', 'com.demo.habithero', Kategorie.gesundheit, 'en'),
    ('Ride Share Lite', 'com.demo.rideshare', Kategorie.sozial, 'it'),
    ('Fokus Garten', 'com.demo.fokus', Kategorie.lernen, 'de'),
    ('Tiny Tanks', 'com.demo.tinytanks', Kategorie.spiel, 'en'),
    ('Rezept Scanner', 'com.demo.rezepte', Kategorie.werkzeug, 'fr'),
    ('Lauf Club', 'com.demo.laufclub', Kategorie.sozial, 'de'),
  ];

  static void anlegen(Daten d, int heute) {
    final z = Random(12);
    d.profile[Daten.ichId] = Profil(
      id: Daten.ichId,
      name: 'Du',
      punkte: Werte.startPunkte,
      vertrauen: Werte.vertrauenStart,
    );
    for (var i = 0; i < _namen.length; i++) {
      final p = Profil(
        id: 'p$i',
        name: _namen[i],
        farbe: i % 8,
        punkte: 100 + z.nextInt(900),
        vertrauen: 30 + z.nextInt(70),
        pro: i % 7 == 0,
        nutzungszugriff: z.nextDouble() < .7,
        getesteteApps: z.nextInt(60),
        durchgehalten: z.nextInt(8),
        abgesprungen: z.nextInt(3),
      );
      p.gesamtPunkte = p.punkte + z.nextInt(2000);
      p.monatsPunkte = z.nextInt(600);
      if (p.getesteteApps > 0) p.abzeichen.add('ersterTest');
      if (p.durchgehalten > 0) p.abzeichen.add('durchgehalten');
      p
        ..bio = _bios[i % _bios.length]
        ..status = _status[i % _status.length]
        ..gestaltung = Gestaltung(
          banner: i % 8,
          hintergrund: const [
            'keiner',
            'waben',
            'sterne',
            'punkte',
            'wellen',
            'gluehwuermchen',
            'konfetti',
            'polarlicht',
          ][i % 8],
          rahmen: const [
            'keiner',
            'ring',
            'doppelt',
            'honig',
            'regenbogen',
          ][i % 5],
        )
        ..spezial = {
          spezialgebiete[i % spezialgebiete.length],
          spezialgebiete[(i * 3 + 1) % spezialgebiete.length],
        }
        ..geraet = const [
          'Samsung Galaxy A54',
          'Google Pixel 8',
          'Xiaomi Redmi Note 12',
          'OnePlus Nord 3',
          'Samsung Galaxy Tab S9',
          'Motorola G84',
        ][i % 6]
        ..android = const [33, 34, 35, 31, 30, 29][i % 6]
        ..mentor = i % 5 == 1;
      d.profile[p.id] = p;
    }
    for (var i = 0; i < _apps.length; i++) {
      final (name, paket, kat, sprache) = _apps[i];
      final a = AppEintrag(
        id: 'd$i',
        besitzerId: 'p$i',
        name: name,
        paket: paket,
        kategorie: kat,
        sprache: sprache,
        bleibtInstalliert: z.nextBool(),
        beschreibung: 'Beispiel-App aus dem Demo-Modus.',
        wasTesten: 'Einmal durchklicken und schauen, ob etwas abstürzt.',
        inSchnell: i % 3 != 2,
        schnellGuthaben: 100 + z.nextInt(200),
        inSechzehn: i % 2 == 0,
        sechzehnGuthaben: 200 + z.nextInt(300),
        schnellTests: z.nextInt(40),
        eingetragenTag: heute - z.nextInt(10),
      );
      for (var k = 0; k < z.nextInt(12); k++) {
        a.sechzehnTester.add('p${(i + k + 1) % _namen.length}');
      }
      // Einige Apps sind schon „ausgeflogen“ (Produktionszugang).
      if (i >= _apps.length - 6) {
        a
          ..produktionszugang = true
          ..inSchnell = false
          ..inSechzehn = false
          ..betaAktiv = i.isEven
          ..betaGuthaben = 200
          ..updateTestAktiv = i % 3 == 0
          ..updateHinweis =
              'Neue Version mit Dunkelmodus, bitte alles durchklicken.'
          ..schaufensterBisTag = i % 4 == 0 ? heute + 5 : null;
      }
      a.gestaltung = Gestaltung(
        banner: (i * 3) % 8,
        hintergrund: const ['waben', 'punkte', 'sterne', 'keiner'][i % 4],
      );
      if (i % 5 == 0) {
        a.umfrage = Umfrage(
          frage: 'Welcher App-Name klingt besser?',
          a: name,
          b: '$name Pro',
        );
      }
      if (i % 4 == 1) {
        a.uebersetzungGesucht.addAll(['de', 'en']..remove(sprache));
      }
      d.apps[a.id] = a;
    }
    for (final (i, g, l) in [
      (
        1,
        'Zu wenig Tester-Aktivität',
        'Tester haben die App nur am ersten Tag geöffnet. Mit einem Schwarm, der täglich testet, ging es beim zweiten Antrag durch.',
      ),
      (
        3,
        'App wirkt unfertig',
        'Platzhaltertexte und leere Bildschirme entfernt, dazu echte Screenshots im Store-Eintrag.',
      ),
      (
        6,
        'Fragen im Antrag zu kurz beantwortet',
        'Konkret beschrieben, welche Fehler Tester gefunden haben und was ich geändert habe.',
      ),
      (
        8,
        'Datenschutzerklärung fehlt oder passt nicht',
        'Eigene Seite mit allen genutzten Diensten (Firebase usw.) verlinkt.',
      ),
    ]) {
      d.wiki.add(
        WikiEintrag(
          id: 'w$i',
          vonId: 'p$i',
          grund: g,
          loesung: l,
          tag: heute - i,
          hilfreich: {for (var k = 0; k < 12 - i; k++) 'p$k'},
        ),
      );
    }
    // Fünf Namensreihen, je eine offene Gruppe Nummer I.
    final fuellung = [13, 8, 3, 1, 0];
    for (var gi = 0; gi < Daten.gruppenReihen.length; gi++) {
      final g = d.gruppeOeffnen(Daten.gruppenReihen[gi]);
      for (var k = 0; k < fuellung[gi]; k++) {
        final idx = (gi * 5 + k) % _apps.length;
        g.mitglieder.add(
          Teilnahme(profilId: 'p$idx', appId: 'd$idx', startTag: heute),
        );
      }
      if (fuellung[gi] > 0) {
        g.chat.add(
          Nachricht(
            id: 'c$gi',
            vonId: 'p${gi * 5}',
            text: 'Hi! Wir warten noch auf ein paar Leute.',
            zeit: DateTime.now().subtract(const Duration(hours: 3)),
          ),
        );
      }
    }
  }

  /// Wie viele Apps ein simulierter Nutzer an einem Tag testet:
  /// je nach Vertrauen zuverlässiger oder wackeliger.
  static int botTestet(Random z, Profil p, int anzahl) {
    final wahrscheinlich = p.vertrauen >= 70
        ? .97
        : p.vertrauen >= 40
        ? .88
        : .65;
    var n = 0;
    for (var i = 0; i < anzahl; i++) {
      if (z.nextDouble() < wahrscheinlich) n++;
    }
    return n;
  }

  /// Simulierte Nutzer: treten Gruppen bei, machen Schnelltests und
  /// tragen sich in der 16-Tage-Liste ein.
  static void tagSimulieren(Daten d, Random z, int tag) {
    final bots = d.profile.values.where((p) => p.id != Daten.ichId).toList();
    for (final g in d.gruppen.values) {
      if (g.phase != GruppenPhase.sammeln) continue;
      final dazu = z.nextInt(4);
      for (
        var i = 0;
        i < dazu && g.mitglieder.length < Werte.gruppenGroesse;
        i++
      ) {
        final frei = bots.where((b) => g.mitglied(b.id) == null).toList();
        if (frei.isEmpty) break;
        final b = frei[z.nextInt(frei.length)];
        final app = d.apps.values
            .where((a) => a.besitzerId == b.id)
            .firstOrNull;
        g.mitglieder.add(
          Teilnahme(profilId: b.id, appId: app?.id, startTag: tag),
        );
      }
      if (g.mitglieder.length >= Werte.gruppenGroesse) {
        g.phase = GruppenPhase.aktiv;
        g.startTag = tag + 1;
      }
    }
    d.offeneGruppenSicherstellen();
    for (final a in d.apps.values) {
      if (a.inSchnell) a.schnellTests += z.nextInt(4);
      if (a.inSechzehn && z.nextDouble() < .4) {
        final b = bots[z.nextInt(bots.length)];
        if (b.id != a.besitzerId && !a.sechzehnTester.contains(b.id)) {
          a.sechzehnTester.add(b.id);
          d.sechzehn.add(
            Teilnahme(profilId: b.id, appId: a.id, startTag: tag + 1),
          );
        }
      }
    }
    // Meine ausgeflogenen Apps: Beta-Feedback, Bugs und Stimmen.
    for (final a in d.meineApps) {
      final b = bots[z.nextInt(bots.length)];
      if ((a.betaAktiv || a.updateTestAktiv) && z.nextDouble() < .6) {
        a.betaFeedback.add(
          BetaFeedback(
            id: 'bf$tag${z.nextInt(99999)}',
            vonId: b.id,
            text: const [
              'Der Login hat beim ersten Mal nicht geklappt, beim zweiten Versuch schon. Sonst läuft alles flüssig.',
              'Die neue Startseite gefällt mir, aber die Schrift ist auf meinem kleinen Handy etwas zu klein.',
              'Nach dem Drehen des Bildschirms war die Liste leer, ich musste die App neu starten.',
            ][z.nextInt(3)],
            tag: tag,
            update: a.updateTestAktiv && !a.betaAktiv,
          ),
        );
      }
      if (z.nextDouble() < .2) {
        a.bugs.add(
          Bug(
            id: 'b$tag${z.nextInt(99999)}',
            vonId: b.id,
            text: 'Beim Zurück-Knopf auf der Einstellungsseite stürzt die App ab.',
            tag: tag,
          ),
        );
      }
      final u = a.umfrage;
      if (u != null && z.nextDouble() < .7) {
        (z.nextBool() ? u.stimmenA : u.stimmenB).add(b.id);
      }
      if (a.uebersetzungGesucht.isNotEmpty && z.nextDouble() < .15) {
        a.uebersetzungen.add(
          Uebersetzung(
            id: 'u$tag${z.nextInt(9999)}',
            vonId: b.id,
            sprache: a.uebersetzungGesucht.first,
            text: '(Übersetzung der Beschreibung von ${b.name})',
          ),
        );
      }
    }
    // Meine Apps bekommen im Demo auch Besuch.
    for (final a in d.meineApps) {
      if (a.inSchnell) a.schnellTests += z.nextInt(5);
      if (a.inSechzehn && z.nextDouble() < .6) {
        final b = bots[z.nextInt(bots.length)];
        if (!a.sechzehnTester.contains(b.id)) {
          a.sechzehnTester.add(b.id);
          d.sechzehn.add(
            Teilnahme(profilId: b.id, appId: a.id, startTag: tag + 1),
          );
        }
      }
      if (z.nextDouble() < .25) {
        a.feedback.add(
          Feedback(
            vonId: bots[z.nextInt(bots.length)].id,
            text: [
              'Läuft gut auf meinem Handy.',
              'Der Zurück-Knopf reagiert manchmal nicht.',
              'Schönes Design!',
              'Bitte einen Dunkelmodus einbauen.',
            ][z.nextInt(4)],
            tag: tag,
          ),
        );
      }
    }
  }

  static const _bios = [
    'Indie-Entwickler aus Graz. Baue kleine Spiele am Wochenende.',
    'Teste alles, was nicht bei drei auf den Bäumen ist.',
    'Student, mache gerade meine erste Flutter-App.',
    'Bugs finden ist mein Hobby.',
    'Ich mag schöne Apps und gutes Feedback.',
    'Tablet-Tester mit viel Geduld.',
  ];

  static const _status = [
    'Teste gerade 15 Apps gleichzeitig',
    'Warte auf den Produktionszugang',
    'Kaffee und Kotlin',
    'Suche Tester für mein Spiel',
    'Im Schwarm unterwegs',
  ];
}
