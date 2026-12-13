import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/vereins_fangliste.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final faenge = [
    Fang(id: '1', fischId: 'hecht', datum: DateTime(2027, 5, 3),
        gewaesser: 'Mattig', laengeCm: 70, gewichtG: 2500),
    Fang(id: '2', fischId: 'hecht', datum: DateTime(2027, 6, 3),
        gewaesser: 'Mattig', gewichtG: 1500),
    Fang(id: '3', fischId: 'hecht', datum: DateTime(2027, 6, 4),
        gewaesser: 'Mattig', zurueckgesetzt: true),
    Fang(id: '4', fischId: 'karpfen', datum: DateTime(2027, 7, 1),
        gewaesser: 'Inn'),
    Fang(id: '5', fischId: 'karpfen', datum: DateTime(2026, 7, 1),
        gewaesser: 'Inn'),
    Fang(id: '6', fischId: 'karpfen', datum: DateTime(2027, 8, 1)),
  ];

  test('Jahr und Revier filtern', () {
    expect(fanglisteFaenge(faenge, 2027, {}).length, 5);
    expect(fanglisteFaenge(faenge, 2027, {'Inn'}).map((f) => f.id), ['4']);
    expect(fanglisteFaenge(faenge, 2027, {ohneRevier}).map((f) => f.id), ['6']);
  });

  test('Summen pro Revier und Art', () {
    final z = fanglisteZeilen(fanglisteFaenge(faenge, 2027, {'Mattig'}));
    expect(z, hasLength(1));
    expect(z.single.entnommen, 2);
    expect(z.single.gramm, 4000);
    expect(z.single.zurueck, 1);
  });

  test('CSV mit Verein und Einzelfängen', () {
    final csv = vereinsFanglisteCsv(
        fanglisteFaenge(faenge, 2027, {'Mattig'}), 2027, 'FV Mattig; Süd', 'max');
    expect(csv.startsWith('﻿'), isTrue);
    expect(csv, contains('"FV Mattig; Süd"'));
    expect(csv, contains(';2;4,0;1'));
    expect(csv, contains('03.05.2027;Mattig;'));
    expect(csv.split('\r\n').where((z) => z.startsWith('0')).length, 2);
  });
}
