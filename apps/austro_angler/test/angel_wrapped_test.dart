import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/angel_wrapped.dart';
import 'package:flutter_test/flutter_test.dart';

Fang _f(String fisch, DateTime d,
        {double? cm,
        int? g,
        String wasser = '',
        String koeder = '',
        String land = 'Oberösterreich',
        bool zurueck = false}) =>
    Fang(
        id: '$fisch$d',
        fischId: fisch,
        datum: d,
        laengeCm: cm,
        gewichtG: g,
        gewaesser: wasser,
        koeder: koeder,
        bundesland: land,
        zurueckgesetzt: zurueck);

void main() {
  final faenge = [
    _f('hecht', DateTime(2026, 5, 3, 7), cm: 78, wasser: 'Mattig', koeder: 'Gummifisch'),
    _f('hecht', DateTime(2026, 5, 3, 9), cm: 62, wasser: 'Mattig', koeder: 'Gummifisch'),
    _f('zander', DateTime(2026, 5, 20), cm: 78, g: 4200, wasser: 'Inn', koeder: 'Wobbler'),
    _f('hecht', DateTime(2026, 8, 1), wasser: 'Mattig', land: 'Südtirol', zurueck: true),
    _f('forelle', DateTime(2026, 8, 2), cm: 30, wasser: 'Inn', koeder: 'Gummifisch'),
    _f('karpfen', DateTime(2025, 7, 1), cm: 90, wasser: 'Attersee'),
  ];

  test('Zahlen für das Jahr', () {
    final w = angelWrapped(faenge, 2026);
    expect(w.faenge, 5);
    expect(w.genug, isTrue);
    expect(w.arten, 3);
    expect(w.topArt, (wert: 'hecht', anzahl: 3));
    expect(w.groesster?.fischId, 'zander'); // gleich lang, aber schwerer
    expect(w.gewaesser, (wert: 'Mattig', anzahl: 3));
    expect(w.besterMonat, (monat: 5, anzahl: 3));
    expect(w.koeder, (wert: 'Gummifisch', anzahl: 3));
    expect(w.angeltage, 4);
    expect(w.laender, ['AT', 'IT']);
    expect(w.zurueckgesetzt, 1);
  });

  test('Wenig Fänge und leeres Jahr', () {
    final w = angelWrapped(faenge, 2025);
    expect(w.faenge, 1);
    expect(w.genug, isFalse);
    final leer = angelWrapped(faenge, 2020);
    expect(leer.faenge, 0);
    expect(leer.topArt, isNull);
    expect(leer.groesster, isNull);
    expect(leer.besterMonat, isNull);
    expect(leer.koeder, isNull);
  });

  test('Saison und Jahre', () {
    expect(wrappedSaison(DateTime(2026, 12, 1)), isTrue);
    expect(wrappedSaison(DateTime(2027, 1, 31)), isTrue);
    expect(wrappedSaison(DateTime(2026, 11, 30)), isFalse);
    expect(wrappedStandardJahr(DateTime(2027, 1, 10)), 2026);
    expect(wrappedStandardJahr(DateTime(2026, 12, 10)), 2026);
    expect(wrappedJahre(faenge, 2027), [2027, 2026, 2025]);
  });
}
