import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/gewaesser_tipps.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Tipp prüfen', () {
    expect(tippFehler('kurz'), isNotNull);
    expect(tippFehler('Parkplatz beim Sportplatz, Zugang über den Damm.'), isNull);
    expect(tippFehler('x' * 301), isNotNull);
    expect(tippFehler('Hier beißt es: 48.2563, 13.0412 am Ufer'), isNotNull);
  });
  test('Status lesen', () {
    expect(TippStatus.aus('freigegeben'), TippStatus.freigegeben);
    expect(TippStatus.aus('quatsch'), TippStatus.offen);
  });
  test('Tipp nur mit Fang am Gewässer', () {
    Fang f(String g) =>
        Fang(id: g, fischId: 'hecht', datum: DateTime(2026), gewaesser: g);
    final faenge = [f('Mattig'), f(' Attersee (Unterach) ')];
    expect(fangAmGewaesser(faenge, 'attersee')?.id, ' Attersee (Unterach) ');
    expect(fangAmGewaesser(faenge, 'Mattig (Mattighofen)')?.id, 'Mattig');
    expect(fangAmGewaesser(faenge, 'Inn'), isNull);
    expect(fangAmGewaesser([f('')], ''), isNull);
  });
}
