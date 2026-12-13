import 'package:austro_angler/main.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:austro_angler/services/kinder.dart';
import 'package:austro_angler/services/speicher.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'}));
    SharedPreferences.setMockInitialValues({});
    await kinderModus.laden();
  });

  test('PIN: ein, falsch, richtig, ändern', () async {
    expect(kinderModus.an, isFalse);
    expect(() => kinderModus.einschalten('12'), throwsArgumentError);
    await kinderModus.einschalten('1234');
    expect(kinderModus.an, isTrue);
    expect(await kinderModus.ausschalten('0000'), isFalse);
    expect(kinderModus.an, isTrue);
    expect(await kinderModus.pinAendern('1234', '9876'), isTrue);
    expect(await kinderModus.ausschalten('1234'), isFalse);
    expect(await kinderModus.ausschalten('9876'), isTrue);
    expect(kinderModus.an, isFalse);
  });

  test('Sticker für Fänge, Arten und Quiz', () async {
    expect(await kinderModus.nachFang('hecht'), ['fang:hecht']);
    expect(await kinderModus.nachFang('hecht'), isEmpty);
    await kinderModus.nachFang('karpfen');
    expect(await kinderModus.nachFang('zander'),
        containsAll(['fang:zander', 'arten:3']));
    expect(await kinderModus.nachQuiz(3, 10), isEmpty);
    expect(await kinderModus.nachQuiz(10, 10),
        containsAll(['quiz:1', 'quiz:alles']));
    // Bleibt nach dem Neuladen erhalten.
    await kinderModus.laden();
    expect(kinderModus.sticker, contains('quiz:alles'));
    expect(stickerInfo('fang:hecht').$2, 'Hecht');
  });

  testWidgets('Kinder-Modus zeigt einfache Startseite ohne Feed',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'sprache': 'de',
      'einfuehrung': true,
      'wasIstNeu': 99,
      'kinder_an': true,
      'kinder_pin': '1234',
    });
    await kinderModus.laden();
    final speicher = await Speicher.oeffnen();
    await tester.pumpWidget(AustroAnglerApp(speicher: speicher));
    await tester.pumpAndSettle();
    expect(find.text('Fang eintragen'), findsOneWidget);
    expect(find.text('Fische kennenlernen'), findsOneWidget);
    expect(find.text('Quiz'), findsOneWidget);
    expect(find.text('Feed'), findsNothing);
    expect(find.text('Meine Sticker'), findsOneWidget);
    await tester.runAsync(() => kinderModus.ausschalten('1234'));
    await tester.pump();
    expect(find.text('Feed'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
  });
}
