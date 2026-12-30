import 'package:austro_angler/i18n/sprache.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:austro_angler/services/zahlen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => fernKonfig.uebernehmen(FernDaten()));

  testWidgets('Texte und Zahlen lassen sich aus der Ferne ändern',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: T('Gewässer')));
    fernKonfig.uebernehmen(FernDaten.aus({
      'bildtexte': {'de|Gewässer': 'Wasser'},
      'zahlen': {'videoSekunden': 20},
    }));
    await tester.pump();
    expect(find.text('Wasser'), findsOneWidget);
    expect(tr('Gewässer'), 'Wasser');
    expect(zahl('videoSekunden'), 20);

    fernKonfig.uebernehmen(FernDaten());
    await tester.pump();
    expect(find.text('Gewässer'), findsOneWidget);
    expect(zahl('videoSekunden'), 10);
  });
}
