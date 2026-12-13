import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/foto_limit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<Fang> faenge(int anzahl, DateTime datum, {bool foto = true}) => [
        for (var i = 0; i < anzahl; i++)
          Fang(id: '${datum.month}-$i', fischId: 'hecht', datum: datum,
              hatFoto: foto),
      ];

  test('10 Fänge mit Foto pro Kalendermonat gratis', () {
    final mai = DateTime(2027, 5, 20);
    final neun = faenge(9, DateTime(2027, 5, 2));
    final zehn = faenge(10, DateTime(2027, 5, 2));
    expect(fotoFaengeImMonat(zehn, mai), 10);
    expect(
        fotoErlaubt(faenge: neun, datum: mai, premiumSchalter: true,
            premium: false),
        isTrue);
    expect(
        fotoErlaubt(faenge: zehn, datum: mai, premiumSchalter: true,
            premium: false),
        isFalse);
    // Anderer Monat und Fänge ohne Foto zählen nicht.
    final gemischt = [
      ...faenge(9, DateTime(2027, 5, 2)),
      ...faenge(5, DateTime(2027, 4, 30)),
      ...faenge(5, DateTime(2027, 5, 3), foto: false).map((f) => Fang(
          id: 'ohne-${f.id}', fischId: f.fischId, datum: f.datum)),
    ];
    expect(
        fotoErlaubt(faenge: gemischt, datum: mai, premiumSchalter: true,
            premium: false),
        isTrue);
    expect(
        fotoErlaubt(faenge: zehn, datum: DateTime(2027, 6, 1),
            premiumSchalter: true, premium: false),
        isTrue);
    // Gleicher Monat im Vorjahr zählt nicht.
    expect(fotoFaengeImMonat(zehn, DateTime(2026, 5, 1)), 0);
  });

  test('Bearbeiteter Fang zählt nicht doppelt', () {
    final zehn = faenge(10, DateTime(2027, 5, 2));
    expect(
        fotoErlaubt(faenge: zehn, datum: DateTime(2027, 5, 9),
            fangId: zehn.first.id, premiumSchalter: true, premium: false),
        isTrue);
  });

  test('Premium oder Schalter aus: kein Limit', () {
    final viele = faenge(50, DateTime(2027, 5, 2));
    final mai = DateTime(2027, 5, 20);
    expect(
        fotoErlaubt(faenge: viele, datum: mai, premiumSchalter: true,
            premium: true),
        isTrue);
    expect(
        fotoErlaubt(faenge: viele, datum: mai, premiumSchalter: false,
            premium: false),
        isTrue);
  });
}
