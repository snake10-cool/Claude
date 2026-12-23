import 'package:austro_angler/services/karten_gruppen.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _P = (double, double);

List<KartenGruppe<_P>> _g(List<_P> p, double zoom,
        {double s = 46, double w = 9, double n = 49.5, double o = 17.5}) =>
    kartenGruppen(p,
        ort: (x) => x, zoom: zoom, sued: s, west: w, nord: n, ost: o);

void main() {
  // 3.000 Punkte über ganz Österreich verteilt.
  final viele = [
    for (var i = 0; i < 3000; i++)
      (46.5 + (i * 37 % 1000) / 1000 * 2.4, 9.6 + (i * 91 % 997) / 997 * 7.4),
  ];

  test('Herausgezoomt: wenige Gruppen, aber kein Punkt geht verloren', () {
    final g = _g(viele, 5);
    expect(g.length, lessThan(40));
    expect(g.fold(0, (s, x) => s + x.punkte.length), viele.length);
  });

  test('Nah dran: jeder Punkt einzeln, auch am selben Ort', () {
    final g = _g([(48.25, 13.04), (48.25, 13.04)], 14);
    expect(g.length, 2);
    expect(g.every((x) => x.einzeln), isTrue);
  });

  test('Verschieben ändert die gemeinsamen Gruppen nicht', () {
    final a = {for (final x in _g(viele, 8, w: 12, o: 14)) x.id};
    final b = {for (final x in _g(viele, 8, w: 12.1, o: 14.1)) x.id};
    expect(a.intersection(b).length, greaterThan(a.length * 0.7));
  });

  test('Außerhalb des Ausschnitts wird nichts gezeichnet', () {
    expect(_g([(40.0, 2.0)], 11, s: 48, w: 13, n: 48.4, o: 13.2), isEmpty);
  });
}
