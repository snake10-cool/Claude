import 'dart:math';

import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/vereine.dart';
import 'package:flutter_test/flutter_test.dart';

Fang _fang(String uid, String fisch, double? cm, DateTime datum) => Fang(
      id: '$uid$fisch$cm',
      fischId: fisch,
      datum: datum,
      laengeCm: cm,
      gewaesser: 'Inn',
      uid: uid,
    );

void main() {
  test('Vereins-Code: 6 Zeichen ohne Verwechsler', () {
    final code = VereinsDienst.neuerCode(Random(1));
    expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
  });

  test('Vereins-Fangstatistik', () {
    final jahr = DateTime(2027);
    final st = vereinsStatistik([
      _fang('a', 'hecht', 70, DateTime(2027, 5, 1)),
      _fang('a', 'hecht', 82, DateTime(2027, 6, 1)),
      _fang('b', 'hecht', 60, DateTime(2027, 6, 2)),
      _fang('b', 'zander', null, DateTime(2027, 6, 3)),
      _fang('b', 'karpfen', 50, DateTime(2026, 6, 3)), // Vorjahr
    ], {'a': 'anna', 'b': 'bert'}, ab: jahr);
    expect(st.faenge, 4);
    expect(st.arten.first.key, 'hecht');
    expect(st.arten.first.value, 3);
    expect(st.groessteJeArt['hecht']!.cm, 82);
    expect(st.groessteJeArt['hecht']!.name, 'anna');
    expect(st.groessteJeArt.containsKey('zander'), isFalse);
    expect(st.groessteJeArt.containsKey('karpfen'), isFalse);
    expect({for (final e in st.anglerFaenge) e.key: e.value},
        {'anna': 2, 'bert': 2});
  });
}
