import 'dart:math';

import '../konfig/werte.dart';
import '../modelle/modelle.dart';
import 'daten.dart';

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
      d.apps[a.id] = a;
    }
    // Drei offene Gruppen, eine davon fast voll.
    for (final (gi, n) in [(0, 13), (1, 8), (2, 3)]) {
      final g = Gruppe(id: 'og$gi', name: 'Gruppe ${101 + gi}');
      for (var k = 0; k < n; k++) {
        final idx = (gi * 5 + k) % _apps.length;
        g.mitglieder.add(
          Teilnahme(profilId: 'p$idx', appId: 'd$idx', startTag: heute),
        );
      }
      g.chat.add(
        Nachricht(
          id: 'c$gi',
          vonId: 'p${gi * 5}',
          text: 'Hi! Wir warten noch auf ein paar Leute.',
          zeit: DateTime.now().subtract(const Duration(hours: 3)),
        ),
      );
      d.gruppen[g.id] = g;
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
    if (d.offeneGruppen.length < 2) {
      final g = Gruppe(
        id: 'og${tag}_${z.nextInt(999)}',
        name: 'Gruppe ${100 + d.gruppen.length + 1}',
      );
      d.gruppen[g.id] = g;
    }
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
}
