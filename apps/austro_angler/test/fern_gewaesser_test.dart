import 'package:austro_angler/services/alle_gewaesser.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Gewässer aus der Ferne ändern und wieder zurücksetzen', () {
    final g = alleGewaesser.liste.first;
    fernKonfig.uebernehmen(FernDaten.aus({
      'gewaesser': {
        g.id: {
          'lat': 48.1,
          'lon': 13.1,
          'preise': {'Tageskarte': 20},
          'fische': ['hecht'],
          'gruen': false,
        },
        'leer': {'lat': 'x'},
      }
    }));
    final neu = alleGewaesser.liste.first;
    expect(neu.position.latitude, 48.1);
    expect(neu.preise.single.euro, 20);
    expect(neu.fischarten, ['hecht']);
    expect(neu.geprueft, isFalse);
    expect(fernKonfig.daten.gewaesser.containsKey('leer'), isFalse);
    fernKonfig.uebernehmen(FernDaten());
    expect(alleGewaesser.liste.first.position, g.position);
    expect(alleGewaesser.liste.first.preise.length, g.preise.length);
  });
}
