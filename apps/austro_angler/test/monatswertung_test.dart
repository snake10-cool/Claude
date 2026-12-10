import 'package:austro_angler/services/fang_dienst.dart';
import 'package:austro_angler/services/monatswertung.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Platz = Rang, Mindestpunkte gelten, niemand rückt nach', () {
    final e = [
      RangEintrag('a', {'name': 'A', 'punkte': 400}),
      RangEintrag('b', {'name': 'B', 'punkte': 100}), // Platz 2 < 150
      RangEintrag('c', {'name': 'C', 'punkte': 90}),
      RangEintrag('d', {'name': 'D', 'punkte': 0}),
    ];
    final p = MonatsDienst.plaetze(e);
    expect(p.map((s) => (s.uid, s.platz)), [('a', 1)]);
  });
  test('Stufe am Monatsende', () {
    expect(stufeBerechnen(5, [500]), Stufe.bronze);
    expect(stufeBerechnen(30, List.filled(10, 200)), Stufe.silber);
    expect(stufeBerechnen(150, List.filled(10, 400)), Stufe.gold);
  });
  test('Gruppen und Premium', () {
    expect(gruppe(3), 0);
    expect(gruppe(5), 1);
    expect(gruppe(10), 2);
    expect(gruppe(50), 3);
    expect(gruppe(51), -1);
    expect(premiumTage(1, Stufe.gold), 365);
    expect(premiumTage(20, Stufe.bronze), 0);
  });
}
