import 'dart:convert';
import 'dart:io';

import 'package:austro_angler/services/umrisse.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final daten = jsonDecode(utf8.decode(gzip.decode(
          File('assets/daten/geometrie.json.gz').readAsBytesSync())))
      as Map<String, dynamic>;
  final u = Umrisse.aus(daten);

  test('Antippen mitten in der Fläche und neben der Linie', () {
    // Ein Quadrat und eine gerade Linie.
    final t = Umrisse.aus({
      'f': {
        'see': [
          [4800000, 1300000, 1000, 0, 0, 1000, -1000, 0, 0, -1000],
        ],
      },
      'l': {
        'bach': [
          [4810000, 1300000, 0, 10000],
        ],
      },
    });
    expect(t.treffer(48.005, 13.005, 10), 'see');
    expect(t.treffer(48.1001, 13.05, 50), 'bach');
    expect(t.treffer(48.11, 13.05, 50), isNull);
    expect(t.treffer(48.005, 13.005, 10, erlaubt: (k) => k != 'see'), isNull);
  });

  test('Attersee und Donau werden mitten drauf gefunden', () {
    expect(u.treffer(47.87, 13.54, 200), contains('|Vöcklabruck'));
    final donau = u.treffer(48.3150, 14.2900, 400);
    expect(donau, isNotNull);
    expect(u.form(donau!)!.teile, isNotEmpty);
  });
}
