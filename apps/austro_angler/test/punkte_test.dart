import 'package:austro_angler/data/haeufigkeit.dart';
import 'package:austro_angler/models/bundesland.dart';
import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/punkte.dart';
import 'package:flutter_test/flutter_test.dart';

Fang _f(String art, double? l, {int? g, bool foto = true, bool zurueck = true,
        DateTime? d}) =>
    Fang(
        id: 'x',
        fischId: art,
        datum: d ?? DateTime(2027, 6, 10),
        laengeCm: l,
        gewichtG: g,
        hatFoto: foto,
        zurueckgesetzt: zurueck);

void main() {
  final jetzt = DateTime(2027, 7, 1);
  test('Rekord-Tippfehler zählt nicht', () {
    expect(fangPruefen(_f('flussbarsch', 120), jetzt: jetzt).stufe,
        Pruefstufe.ungueltig);
    expect(fangPunkte(_f('flussbarsch', 120), jetzt: jetzt), 0);
  });
  test('Nahe Rekord ohne Foto zählt nicht, mit Foto schon', () {
    expect(fangPruefen(_f('hecht', 140, foto: false), jetzt: jetzt).zaehlt,
        isFalse);
    expect(fangPruefen(_f('hecht', 140), jetzt: jetzt).stufe,
        Pruefstufe.verdaechtig);
  });
  test('Gewicht passt nicht zur Länge', () {
    expect(fangPruefen(_f('karpfen', 50, g: 40000), jetzt: jetzt).zaehlt,
        isFalse);
  });
  test('Fair: großer Barsch schlägt mittleren Wels nicht automatisch', () {
    final barsch = fangPunkte(_f('flussbarsch', 50), jetzt: jetzt);
    final wels = fangPunkte(_f('wels', 110), jetzt: jetzt);
    expect(barsch, greaterThan(wels));
  });
  test('Winter zählt mehr', () {
    expect(fangPunkte(_f('hecht', 70, d: DateTime(2027, 1, 10)), jetzt: jetzt),
        greaterThan(fangPunkte(_f('hecht', 70), jetzt: jetzt)));
  });
  test('Doppelte zählen einmal, max 10 pro Tag', () {
    final viele = List.generate(30, (i) => _f('rotauge', 20.0 + i % 15));
    expect(punkteSumme(viele, jetzt: jetzt),
        lessThanOrEqualTo(10 * fangPunkte(_f('rotauge', 34), jetzt: jetzt)));
    expect(punkteSumme([_f('hecht', 70), _f('hecht', 70)], jetzt: jetzt),
        fangPunkte(_f('hecht', 70), jetzt: jetzt));
  });
  test('Seltenheit nach Gewässer: Huchen in der Donau selten, Brachse häufig', () {
    double s(String art, String gew, Bundesland l) => seltenheitGeschaetzt(Fang(
        id: art, fischId: art, datum: DateTime(2027), gewaesser: gew,
        bundesland: l.name));
    expect(s('huchen', 'Donau', Bundesland.noe), greaterThan(1.8));
    expect(s('brachse', 'Donau', Bundesland.noe), lessThan(0.8));
    expect(s('reinanke', 'Attersee', Bundesland.ooe), lessThan(0.8));
    expect(s('zander', 'Attersee', Bundesland.ooe), greaterThan(1.5));
    // Gleiche Art, anderes Gewässer: Hecht im Forellenbach ist selten.
    expect(s('hecht', 'Lammer', Bundesland.sbg),
        greaterThan(s('hecht', 'Irrsee', Bundesland.ooe)));
  });
  test('Community-Fänge verschieben die Schätzung', () {
    expect(anteilGemischt(0.1, 0, 0), closeTo(0.1, 1e-9));
    expect(anteilGemischt(0.1, 50, 100), greaterThan(0.3));
    expect(seltenheitsFaktor(0.01, 10), 2.5);
  });
}
