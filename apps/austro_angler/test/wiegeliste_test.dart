import 'package:austro_angler/services/wettfischen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Wiegen addiert Gewicht und Stück, merkt den längsten', () {
    var e = const WiegeEintrag(id: 'a', name: 'anna');
    e = e.mitFisch(gramm: 1200, cm: 45);
    e = e.mitFisch(gramm: 800, cm: 38);
    expect(e.gewichtG, 2000);
    expect(e.stueck, 2);
    expect(e.laengsterCm, 45);
  });

  test('Rangliste nach Gewicht, dann längster Fisch', () {
    const a = WiegeEintrag(id: 'a', name: 'a', gewichtG: 3000, laengsterCm: 50);
    const b = WiegeEintrag(id: 'b', name: 'b', gewichtG: 4000, laengsterCm: 40);
    const c = WiegeEintrag(id: 'c', name: 'c', gewichtG: 3000, laengsterCm: 60);
    expect(wiegeRangliste([a, b, c]).map((e) => e.id), ['b', 'c', 'a']);
  });

  test('Gewicht als Text', () {
    expect(gewichtText(850), '850 g');
    expect(gewichtText(2350), '2,35 kg');
  });
}
