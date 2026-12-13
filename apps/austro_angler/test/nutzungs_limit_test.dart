import 'package:austro_angler/services/nutzungs_limit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final jetzt = DateTime(2026, 12, 10, 12); // Donnerstag
  final dieseWoche = [
    DateTime(2026, 12, 7, 8),
    DateTime(2026, 12, 8),
    DateTime(2026, 12, 9)
  ];
  final letzteWoche = [DateTime(2026, 12, 6, 23), DateTime(2026, 12, 1)];

  test('Woche beginnt am Montag', () {
    expect(wochenBeginn(jetzt), DateTime(2026, 12, 7));
    expect(nutzungenInWoche([...dieseWoche, ...letzteWoche], jetzt), 3);
    expect(nutzungenImMonat([...dieseWoche, ...letzteWoche], jetzt), 5);
  });

  test('Zielfisch 3× pro Woche, nur mit Premium-Schalter', () {
    bool z(List<DateTime> n, {bool schalter = true, bool premium = false}) =>
        zielfischErlaubt(
            nutzungen: n,
            jetzt: jetzt,
            premiumSchalter: schalter,
            premium: premium);
    expect(z(dieseWoche.take(2).toList()), isTrue);
    expect(z(dieseWoche), isFalse);
    expect(z(letzteWoche), isTrue);
    expect(z(dieseWoche, premium: true), isTrue);
    expect(z(dieseWoche, schalter: false), isTrue);
  });

  test('CSV 3× und KI-Foto 5× pro Monat, KI-Berater 3× pro Woche', () {
    final monat = [...dieseWoche, ...letzteWoche]; // 5 im Dezember
    expect(
        csvErlaubt(
            nutzungen: monat.take(2), jetzt: jetzt,
            premiumSchalter: true, premium: false),
        isTrue);
    expect(
        csvErlaubt(
            nutzungen: monat, jetzt: jetzt,
            premiumSchalter: true, premium: false),
        isFalse);
    expect(
        kiFotoErlaubt(
            nutzungen: monat.take(4), jetzt: jetzt,
            premiumSchalter: true, premium: false),
        isTrue);
    expect(
        kiFotoErlaubt(
            nutzungen: monat, jetzt: jetzt,
            premiumSchalter: true, premium: false),
        isFalse);
    expect(
        kiFotoErlaubt(
            nutzungen: monat, jetzt: DateTime(2027, 1, 2),
            premiumSchalter: true, premium: false),
        isTrue);
    expect(
        kiBeraterErlaubt(
            nutzungen: dieseWoche, jetzt: jetzt,
            premiumSchalter: true, premium: false),
        isFalse);
    expect(
        kiBeraterErlaubt(
            nutzungen: dieseWoche, jetzt: jetzt,
            premiumSchalter: true, premium: true),
        isTrue);
  });
}
