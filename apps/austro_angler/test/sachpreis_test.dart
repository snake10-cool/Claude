import 'package:austro_angler/services/sachpreis.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Adresse prüfen', () {
    const gut = Adresse(
        name: 'Max Muster', strasse: 'Hauptstraße 1', plz: '4020', ort: 'Linz');
    expect(adresseFehler(gut), isNull);
    expect(gut.etikett, 'Max Muster\nHauptstraße 1\n4020 Linz\nÖsterreich');
    expect(
        adresseFehler(const Adresse(
            name: 'Ma', strasse: 'Hauptstraße 1', plz: '4020', ort: 'Linz')),
        isNotNull);
    expect(
        adresseFehler(const Adresse(
            name: 'Max Muster', strasse: 'Hauptstraße 1', plz: '40', ort: 'Linz')),
        isNotNull);
    expect(
        adresseFehler(const Adresse(
            name: 'Max Muster', strasse: 'Weg 2', plz: '80331', ort: 'München',
            land: 'Deutschland')),
        isNull);
  });
}
