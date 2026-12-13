import 'package:austro_angler/data/neuigkeiten.dart';
import 'package:austro_angler/screens/neu_screen.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Stand folgt der Version', () {
    expect(neuigkeitenStandFuer('1.0'), 13);
    expect(neuigkeitenStandFuer('1.2'), 15);
    expect(neuigkeitenStandFuer('1.3'), greaterThan(neuigkeitenStandFuer('1.2')));
    expect(neuigkeitenStandFuer('9.9'), lessThan(99)); // Tests: wasIstNeu 99
  });

  test('Nur freigegebene Versionen, neueste zuerst', () {
    final a = neuigkeitenAbschnitte('1.2', (_) => true);
    expect(a.map((e) => e.$1), ['1.2', '1.1', '1.0']);
    final b = neuigkeitenAbschnitte('1.2', (f) => f != 'ausland');
    expect(b.first.$2.where((n) => n.funktion == 'ausland'), isEmpty);
    expect(neuigkeitenAbschnitte('1.6', (_) => false).map((e) => e.$1),
        ['1.0']); // Punkte ohne Schalter bleiben
  });

  test('Jede Neuigkeit hängt an einem bekannten Schalter', () {
    for (final v in neuigkeiten.keys) {
      expect(versionNamen.containsKey(v) || v == '1.0', isTrue);
      for (final n in neuigkeiten[v]!) {
        if (n.funktion != null) {
          expect(fernFunktionen.containsKey(n.funktion), isTrue,
              reason: n.funktion);
        }
      }
    }
  });
}
