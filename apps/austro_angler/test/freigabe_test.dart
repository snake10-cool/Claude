import 'package:austro_angler/services/fern_konfig.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Versionen vergleichen', () {
    expect(versionVergleich('1.10', '1.9'), 1);
    expect(versionVergleich('1.4', '1.4.0'), 0);
    expect(versionVergleich('1.3', '1.4'), -1);
  });

  test('neue Funktionen erst nach Freigabe', () {
    expect(FernDaten.aus({}).freigegeben('karte'), isTrue);
    expect(FernDaten.aus({}).freigegeben('urlaub'), isFalse);
    expect(FernDaten.aus({}).freigegeben('feed'), isTrue);
    expect(FernDaten.aus({'freigabe': '1.1'}).freigegeben('urlaub'), isTrue);
    final d = FernDaten.aus({
      'freigabe': '1.1',
      'versionen': {'urlaub': '1.5'},
    });
    expect(d.freigegeben('urlaub'), isFalse);
    expect(d.freigegeben('darf_ich'), isTrue);
  });

  test('Freigabe am Termin', () {
    final d = FernDaten.aus({});
    expect(d.freigegeben('darf_ich', DateTime(2027, 1, 18)), isFalse);
    expect(d.freigegeben('darf_ich', DateTime(2027, 1, 19)), isTrue);
    final v = FernDaten.aus({'termine': {'1.1': '2027-02-01'}});
    expect(v.freigegeben('darf_ich', DateTime(2027, 1, 20)), isFalse);
  });
}
