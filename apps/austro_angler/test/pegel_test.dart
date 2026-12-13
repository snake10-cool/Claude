import 'package:austro_angler/services/fern_konfig.dart';
import 'package:austro_angler/services/pegel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _abo = PegelAbo(
  gewaesserId: 'inn-braunau',
  gewaesserName: 'Inn',
  lat: 48.26,
  lon: 13.04,
  messgroesse: Messgroesse.wasserstand,
  ueber: true,
  schwelle: 300,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'}));
  });

  test('Alarm löst über bzw. unter der Schwelle aus', () {
    expect(_abo.ausgeloest(const PegelWert(wasserstand: 320)), isTrue);
    expect(_abo.ausgeloest(const PegelWert(wasserstand: 280)), isFalse);
    expect(_abo.ausgeloest(const PegelWert(temperatur: 20)), isFalse);
    const kalt = PegelAbo(
        gewaesserId: 'x', gewaesserName: 'X', lat: 0, lon: 0,
        messgroesse: Messgroesse.temperatur, ueber: false, schwelle: 8);
    expect(kalt.ausgeloest(const PegelWert(temperatur: 7.5)), isTrue);
  });

  test('Abo als JSON hin und zurück', () {
    final zurueck = PegelAbo.ausJson(_abo.toJson())!;
    expect(zurueck.schluessel, _abo.schluessel);
    expect(zurueck.schwelle, 300);
    expect(PegelAbo.ausJson({'id': 'x'}), isNull);
  });

  test('Ohne Quelle in der Fern-Konfig: nicht verfügbar', () {
    expect(pegelDienst.verfuegbar, isFalse);
    fernKonfig.uebernehmen(FernDaten.aus(
        {'freigabe': '9.9', 'pegelQuelle': 'https://pegel.example/{id}'}));
    expect(pegelDienst.verfuegbar, isTrue);
  });

  test('JSON-Quelle setzt Vorlage ein und liest die Antwort', () async {
    late Uri gefragt;
    final q = JsonPegelQuelle('https://p.example/w?id={id}&lat={lat}&lon={lon}',
        client: MockClient((r) async {
      gefragt = r.url;
      return http.Response('{"wasserstand": 182, "temperatur": 11.4}', 200);
    }));
    final w = await q.laden('inn-braunau', const LatLng(48.26, 13.04));
    expect(gefragt.queryParameters['id'], 'inn-braunau');
    expect(gefragt.queryParameters['lat'], '48.2600');
    expect(w!.wasserstand, 182);
    expect(w.temperatur, 11.4);
  });

  test('Abos speichern und abbestellen', () async {
    await pegelDienst.abonnieren(_abo);
    await pegelDienst.abonnieren(_abo); // ersetzt, nicht doppelt
    expect((await pegelDienst.abos()).length, 1);
    await pegelDienst.abbestellen(_abo);
    expect(await pegelDienst.abos(), isEmpty);
  });
}
