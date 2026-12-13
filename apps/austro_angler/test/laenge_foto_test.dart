import 'package:austro_angler/screens/messen_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Länge aus Bezug und Fisch', () {
    // Bankomatkarte 8,56 cm = 100 px, Fisch 500 px → 42,8 cm.
    final l = laengeAusFoto(const Offset(0, 0), const Offset(100, 0),
        const Offset(10, 10), const Offset(310, 410), 8.56);
    expect(l, closeTo(42.8, 0.001));
  });

  test('Unbrauchbare Eingaben', () {
    expect(laengeAusFoto(Offset.zero, const Offset(2, 0), Offset.zero,
        const Offset(100, 0), 8), isNull);
    expect(laengeAusFoto(Offset.zero, const Offset(50, 0), Offset.zero,
        const Offset(100, 0), 0), isNull);
  });

  test('Auswahl enthält Feuerzeug, Karte, Schachtel und eigenen Wert', () {
    final werte = {for (final r in messReferenzen) r.$2};
    expect(werte, containsAll([8.0, 8.56, 8.8, 0]));
  });
}
