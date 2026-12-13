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
    expect(premiumTage(20, Stufe.bronze), 7);
    expect(premiumTage(50, Stufe.gold), 7);
    expect(premiumTage(51, Stufe.gold), 0);
  });
  test('Gewinne: Top 10 Pokal + Rahmen, Platz 11–50 Abzeichen + 1 Woche', () {
    final t = monatsthemen[3]!;
    for (final platz in [1, 4, 6, 10]) {
      final s = sammelstuecke(platz, t);
      expect(s.any((x) => x.contains('Pokal')), isTrue, reason: '$platz');
      expect(s.any((x) => x.contains('Profilrahmen')), isTrue, reason: '$platz');
      expect(s.any((x) => x.contains('Titel')), isTrue, reason: '$platz');
      expect(premiumTage(platz, Stufe.bronze), greaterThanOrEqualTo(7));
    }
    expect(premiumTage(1, Stufe.bronze), greaterThan(premiumTage(11, Stufe.bronze)));
    for (final platz in [11, 30, 50]) {
      final s = sammelstuecke(platz, t);
      expect(s, ['🏅 Top-50-Abzeichen']);
      for (final st in Stufe.values) {
        expect(premiumTage(platz, st), 7);
      }
    }
    expect(sammelstuecke(51, t), isEmpty);
  });
  test('Feier gestaffelt: 1 > Top 3 > Top 10 > 11–50', () {
    final eins = feierFuer(1), drei = feierFuer(3), zehn = feierFuer(10);
    final rest = feierFuer(30);
    expect(eins.feuerwerk, isTrue);
    expect(eins.symbol, '👑');
    expect(drei.symbol, '🏆');
    expect(drei.feuerwerk, isFalse);
    expect(zehn.gold, isTrue);
    expect(rest.gold, isFalse);
    expect(eins.dauer > drei.dauer && drei.dauer > zehn.dauer, isTrue);
    expect(zehn.dauer > rest.dauer, isTrue);
    expect(eins.teilchen > drei.teilchen && drei.teilchen > zehn.teilchen &&
        zehn.teilchen > rest.teilchen, isTrue);
  });
}
