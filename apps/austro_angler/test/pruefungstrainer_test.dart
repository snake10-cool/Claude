import 'package:austro_angler/data/fische.dart';
import 'package:austro_angler/main.dart';
import 'package:austro_angler/screens/pruefung_screen.dart';
import 'package:austro_angler/services/speicher.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:austro_angler/models/bundesland.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:austro_angler/services/pruefungstrainer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'})));

  test('Jedes Land hat einen Katalog mit gültigen Fragen', () {
    for (final land in Bundesland.values) {
      final fragen = trainerFragen(land);
      expect(fragen.length, greaterThan(40), reason: land.name);
      for (final f in fragen) {
        expect(f.antworten.toSet().length, 4, reason: f.text);
      }
    }
  });

  test('OÖ-Fragen nur für Oberösterreich, keine österreichischen Rechtsfragen in Italien', () {
    bool ooe(Bundesland l) => trainerFragen(l)
        .any((f) => f.text.contains('OÖ') || f.text.contains('Oberösterreich'));
    expect(ooe(Bundesland.ooe), isTrue);
    expect(ooe(Bundesland.tirol), isFalse);
    expect(trainerFragen(Bundesland.suedtirol).any((f) => f.thema == 'Recht'),
        isFalse);
  });

  test('Regel-Fragen stimmen mit den App-Regeln überein', () {
    for (final land in [Bundesland.ooe, Bundesland.sbg, Bundesland.tirol]) {
      final fragen = regelFragen(land);
      expect(fragen, isNotEmpty);
      final hecht = fischById('hecht')!.regel(land);
      for (final f in fragen.where((f) =>
          f.text.contains('Brittelmaß') && f.text.contains('„Hecht“'))) {
        expect(f.antworten.first, '${hecht.mindestmassCm} cm');
      }
    }
  });

  test('Prüfungsregel: Standard und Fern-Konfig', () {
    final std = pruefungsRegel(Bundesland.tirol, {});
    expect(std.fragen, 25);
    expect(std.grenze, 0.8);
    final eigen = pruefungsRegel(Bundesland.tirol, {
      'pruefungsRegeln': {
        'Tirol': {'fragen': 30, 'minuten': 20, 'grenze': 0.75},
      },
    });
    expect(eigen.fragen, 30);
    expect(eigen.zeit, const Duration(minutes: 20));
    expect(bestanden(23, 30, 0.75), isTrue);
    expect(bestanden(22, 30, 0.75), isFalse);
    expect(bestanden(20, 25, 0.8), isTrue);
  });

  testWidgets('Prüfungstrainer: Thema wählen und Runde starten',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        {'sprache': 'de', 'einfuehrung': true, 'wasIstNeu': 99});
    final speicher = await Speicher.oeffnen();
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    await tester.pump();
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
        MaterialPageRoute(builder: (_) => const PruefungScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Prüfung in'), findsOneWidget);
    expect(find.text('Alle Themen'), findsOneWidget);
    await tester.tap(find.text('Recht'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Runde starten'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Frage 1 von'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
