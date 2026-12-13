import 'package:austro_angler/data/ortsnamen.dart';
import 'package:austro_angler/models/bundesland.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    ortsnamenArt = OrtsnamenArt.deutsch;
    fernKonfig.uebernehmen(FernDaten());
  });

  test('Namen umschalten', () {
    expect(ortsname('Etsch bei Meran', OrtsnamenArt.italienisch),
        'Adige bei Merano');
    expect(ortsname('Lago di Caldaro', OrtsnamenArt.deutsch), 'Kalterer See');
    expect(ortsname('Kalterer See (Kaltern)', OrtsnamenArt.beide),
        'Kalterer See/Lago di Caldaro (Kaltern/Caldaro)');
    // Nur ganze Wörter
    expect(ortsname('Ahrntal und Ahr', OrtsnamenArt.italienisch),
        'Valle Aurina und Aurino');
    expect(ortsname('Bozener Boden', OrtsnamenArt.italienisch), 'Bozener Boden');
  });

  test('Nur Südtirol und nur mit Schalter', () {
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9'}));
    ortsnamenArt = OrtsnamenArt.italienisch;
    expect(ortsnameFuer(Bundesland.suedtirol, 'Bozen'), 'Bolzano');
    expect(ortsnameFuer(Bundesland.tirol, 'Bozen'), 'Bozen');
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9', 'aus': ['ortsnamen']}));
    expect(ortsnameFuer(Bundesland.suedtirol, 'Bozen'), 'Bozen');
  });
}
