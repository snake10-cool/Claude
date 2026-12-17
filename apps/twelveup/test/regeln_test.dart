import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:twelveup/dienste/daten.dart';
import 'package:twelveup/dienste/filter.dart';
import 'package:twelveup/i18n/en.dart';
import 'package:twelveup/konfig/werte.dart';
import 'package:twelveup/logik/punkte.dart';
import 'package:twelveup/main.dart';
import 'package:twelveup/modelle/modelle.dart';
import 'package:twelveup/screens/meine_apps.dart';

void main() {
  group('Regeln', () {
    test('Vertrauen macht Preise billiger oder teurer', () {
      expect(Regeln.kosten(300, 50), 300);
      expect(Regeln.kosten(300, 90), 240);
      expect(Regeln.kosten(300, 10), 450);
    });

    test('12 von 15 sind genau 80 %', () {
      expect(Regeln.mindestApps(15), 12);
    });

    test('Gruppentag: genug getestet gibt Punkte', () {
      final e = Regeln.gruppenTag(getestet: 15, andere: 15, strikesBisher: 0);
      expect(e.punkte, 15 * Werte.gruppePunkteProApp);
      expect(e.perfekt, isTrue);
      final f = Regeln.gruppenTag(getestet: 12, andere: 15, strikesBisher: 0);
      expect(f.punkte, 12 * Werte.gruppePunkteProApp);
      expect(f.perfekt, isFalse);
      expect(f.strikes, 0);
    });

    test('Strikes: 0 Punkte, dann Minus, dann Rauswurf', () {
      final a = Regeln.gruppenTag(getestet: 5, andere: 15, strikesBisher: 0);
      expect((a.punkte, a.strikes, a.raus), (0, 1, false));
      final b = Regeln.strike(1);
      expect((b.punkte, b.raus), (-Werte.strikeZweiMinus, false));
      final c = Regeln.strike(2);
      expect(
        (c.punkte, c.raus, c.vertrauen),
        (-Werte.strikeDreiMinus, true, Werte.strikeDreiVertrauen),
      );
    });

    test('Perfekte Gruppe bringt ca. 570 Plus', () {
      final plus =
          15 * Werte.gruppePunkteProApp * Werte.gruppenTage +
          Regeln.gruppenBonus(perfekt: true) -
          Werte.gruppeBeitreten;
      expect(plus, 570);
    });

    test('Zufall bevorzugt wenige Tester, Pro hat Vorsprung', () {
      final apps = [('a', 3, false), ('b', 10, true), ('c', 5, true)];
      final r = Regeln.zuteilen(
        apps,
        tester: (x) => x.$2,
        pro: (x) => x.$3,
        zaehler: 1,
        zufall: Random(1),
      );
      expect(r!.$1, 'c'); // 5 - 3 = 2 < 3
      final s = Regeln.zuteilen(
        [('a', 1, false), ('b', 10, true)],
        tester: (x) => x.$2,
        pro: (x) => x.$3,
        zaehler: Werte.proJedeNteZuteilung,
        zufall: Random(1),
      );
      expect(s!.$1, 'b'); // jede n-te geht an Pro
    });

    test('Bot-Erkennung', () {
      expect(Regeln.wirktWieBot(List.filled(30, 200)), isTrue);
      expect(
        Regeln.wirktWieBot([for (var i = 0; i < 30; i++) 150 + (i * 37) % 300]),
        isFalse,
      );
    });
  });

  test('Römische Zahlen', () {
    expect([1, 2, 4, 9, 12, 40].map(roemisch).toList(), [
      'I',
      'II',
      'IV',
      'IX',
      'XII',
      'XL',
    ]);
  });

  test('Play-Store-Link wird zum Paketnamen', () {
    expect(
      paketAusLink(
        'https://play.google.com/store/apps/details?id=com.snake10.austroangler&hl=de',
      ),
      'com.snake10.austroangler',
    );
    expect(paketAusLink(' com.a.b '), 'com.a.b');
  });

  test('Wortfilter', () {
    expect(Filter.saeubern('du Arschloch'), 'du *********');
    expect(Filter.saeubern('Hallo'), 'Hallo');
  });

  test('Englische Tabelle hat keine leeren Einträge', () {
    expect(englisch.values.every((v) => v.isNotEmpty), isTrue);
  });

  group('Daten (Demo)', () {
    late Daten d;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      d = await Daten.laden();
    });

    test('Start mit Startguthaben und Demo-Daten', () {
      expect(d.ich.punkte, Werte.startPunkte);
      expect(d.schnellListe, isNotEmpty);
      expect(d.offeneGruppen, isNotEmpty);
      expect(d.offeneGruppen.map((g) => g.name), contains('Night Owls I'));
    });

    test('Schnelltest gibt nach 2 Minuten Punkte, einmal', () {
      final a = d.schnellListe.first;
      d.schnelltestStarten(a);
      d.demoGetestet(a.id);
      expect(d.ich.punkte, Werte.startPunkte + Werte.schnelltestPunkte);
      d.demoGetestet(a.id);
      expect(d.ich.punkte, Werte.startPunkte + Werte.schnelltestPunkte);
    });

    test('Guthaben einzahlen und zu 100 % zurückholen', () {
      expect(
        d.appEintragen(
          name: 'Meine',
          paket: 'com.test.meine',
          kategorie: Kategorie.spiel,
          sprache: 'de',
          bleibtInstalliert: false,
          beschreibung: '',
          wasTesten: '',
        ),
        isNull,
      );
      final a = d.meineApps.first;
      expect(d.guthabenEinzahlen(a, schnell: true, betrag: 100), isNull);
      expect(d.ich.punkte, Werte.startPunkte - 100);
      expect(a.inSchnell, isTrue);
      d.guthabenZurueck(a, schnell: true);
      expect(d.ich.punkte, Werte.startPunkte);
      expect(a.inSchnell, isFalse);
    });

    test('Gruppe beitreten, füllen und Tage durchspielen', () {
      d.appEintragen(
        name: 'Meine',
        paket: 'com.test.meine',
        kategorie: Kategorie.spiel,
        sprache: 'de',
        bleibtInstalliert: false,
        beschreibung: '',
        wasTesten: '',
      );
      final g = d.offeneGruppen.first;
      expect(d.gruppeBeitreten(g, d.meineApps.first), isNull);
      expect(d.ich.punkte, Werte.startPunkte - Werte.gruppeBeitreten);
      for (var i = 0; i < 25; i++) {
        d.demoNaechsterTag();
      }
      expect(g.phase, isNot(GruppenPhase.sammeln));
      // Nach dem Ende macht die nächste Nummer der Reihe auf.
      expect(d.gruppen.values.map((x) => x.name), contains('${g.serie} II'));
      // Ich habe nie getestet: nach 3 Strikes raus.
      expect(g.mitglied(Daten.ichId)!.raus, isTrue);
    });
  });

  testWidgets('App startet und zeigt Heute', (tester) async {
    SharedPreferences.setMockInitialValues({'erklaerung-gesehen': true});
    final (d, p) = (await tester.runAsync(
      () async => (await Daten.laden(), await SharedPreferences.getInstance()),
    ))!;
    await tester.pumpWidget(TwelveUpApp(daten: d, prefs: p));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('TwelveUp'), findsWidgets);
    expect(find.byType(NavigationBar), findsOneWidget);
    // Alle Tabs einmal öffnen: keine Layout-Fehler.
    for (final icon in [
      Icons.bolt_outlined,
      Icons.event_repeat_outlined,
      Icons.groups_outlined,
      Icons.person_outline,
    ]) {
      await tester.tap(find.byIcon(icon));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });
}
