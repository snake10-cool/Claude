import 'package:austro_angler/services/fern_konfig.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Versionen vergleichen', () {
    expect(versionVergleich('1.10', '1.9'), 1);
    expect(versionVergleich('1.4', '1.4.0'), 0);
    expect(versionVergleich('1.3', '1.4'), -1);
  });

  test('neue Funktionen erst nach Freigabe', () {
    expect(FernDaten.aus({}).freigegeben('punkte'), isFalse);
    expect(FernDaten.aus({}).freigegeben('karte'), isTrue);
    expect(FernDaten.aus({'freigabe': '1.4'}).freigegeben('punkte'), isTrue);
    final d = FernDaten.aus({
      'freigabe': '1.4',
      'versionen': {'punkte': '1.5'},
    });
    expect(d.freigegeben('punkte'), isFalse);
    expect(d.freigegeben('urlaub'), isTrue);
  });
}
