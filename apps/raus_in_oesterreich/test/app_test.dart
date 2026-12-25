import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:raus_in_oesterreich/main.dart';
import 'package:raus_in_oesterreich/speicher.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory ordner;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ordner = Directory.systemTemp.createTempSync('raus');
  });
  tearDown(() => ordner.deleteSync(recursive: true));

  Speicher speicher(Future<http.Response> Function(http.Request) antwort) => Speicher(
      client: MockClient(antwort), ordner: ordner, jetzt: () => DateTime(2026, 12, 25, 9));

  Future<http.Response> linz(http.Request r) async =>
      http.Response.bytes(File('test/daten/linz.xml').readAsBytesSync(), 200);

  Future<void> zeigen(WidgetTester t, Speicher s) async {
    t.view.physicalSize = const Size(1080, 2280);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.runAsync(s.starten);
    await t.pumpWidget(RausApp(speicher: s));
    await t.pumpAndSettle();
  }

  testWidgets('lädt live, filtert, merkt und zeigt Details', (t) async {
    final s = speicher(linz);
    await zeigen(t, s);
    expect(s.fehler, isEmpty);
    expect(find.textContaining('Treffer, Stand 09:00'), findsOneWidget);
    final alle = s.alle.length;
    expect(alle, greaterThan(68));

    await t.enterText(find.byType(TextField), 'stadtmarkt hauptplatz');
    await t.pumpAndSettle();
    expect(find.textContaining('1 Treffer'), findsOneWidget);
    await t.tap(find.byTooltip('Merken').first);
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Stadtmarkt Hauptplatz').first);
    await t.pumpAndSettle();
    expect(find.text('Quelle: Linztermine'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('Gemerkt'));
    await t.pumpAndSettle();
    expect(find.textContaining('1 Treffer'), findsOneWidget);

    await t.tap(find.byTooltip('Suche löschen'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ausflüge'));
    await t.pumpAndSettle();
    expect(find.text('45 Treffer'), findsOneWidget);
    await t.tap(find.byTooltip('Filter'));
    await t.pumpAndSettle();
    await t.tap(find.text('Tirol'));
    await t.tap(find.text('Anzeigen'));
    await t.pumpAndSettle();
    expect(find.text('5 Treffer'), findsOneWidget);
    await t.tap(find.text('Heute'));
    await t.pumpAndSettle();
    expect(find.text('4 Treffer'), findsOneWidget);
  });

  testWidgets('zeigt ohne Internet gespeicherte Termine und einen Hinweis', (t) async {
    final an = speicher(linz);
    await t.runAsync(an.starten);
    final aus = Speicher(
        client: MockClient((_) async => throw const SocketException('offline')),
        ordner: ordner,
        jetzt: () => DateTime(2026, 12, 25, 20));
    await zeigen(t, aus);
    // Manches vom Vormittag ist um 20 Uhr schon vorbei.
    expect(aus.alle.length, greaterThan(68));
    expect(find.textContaining('nicht vollständig erreichbar'), findsOneWidget);
  });

  // Bilder zum Ansehen: BILDER=/ordner flutter test test/app_test.dart
  final ziel = Platform.environment['BILDER'];
  testWidgets('Bilder', skip: ziel == null, (t) async {
    final wurzel = Platform.environment['FLUTTER_ROOT'];
    final schriften = '$wurzel/bin/cache/artifacts/material_fonts';
    for (final (name, datei) in [
      ('Roboto', 'Roboto-Regular.ttf'),
      ('MaterialIcons', 'MaterialIcons-Regular.otf'),
    ]) {
      final bytes = File('$schriften/$datei').readAsBytesSync();
      await (FontLoader(name)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    final xml = File(Platform.environment['LINZ_XML']!).readAsBytesSync();
    await zeigen(t, speicher((_) async => http.Response.bytes(xml, 200)));
    Future<void> bild(String n) =>
        expectLater(find.byType(MaterialApp), matchesGoldenFile('$ziel/$n.png'));
    await bild('1_termine');
    await t.tap(find.byTooltip('Filter'));
    await t.pumpAndSettle();
    await bild('2_filter');
    await t.tap(find.text('Anzeigen'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ausflüge'));
    await t.pumpAndSettle();
    await bild('3_ausfluege');
    await t.tap(find.byTooltip('Quellen und Einstellungen'));
    await t.pumpAndSettle();
    await bild('4_quellen');
  });
}
