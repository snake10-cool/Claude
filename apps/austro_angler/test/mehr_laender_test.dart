import 'package:austro_angler/data/fische.dart';
import 'package:austro_angler/data/gewaesser.dart';
import 'package:austro_angler/models/bundesland.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => fernKonfig.uebernehmen(FernDaten()));

  test('Urlaubsländer nur mit Schalter mehr_laender', () {
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9', 'aus': ['mehr_laender']}));
    expect(sichtbareLaender(), isNot(contains(Bundesland.kroatien)));
    expect(sichtbareLaender(), contains(Bundesland.bayern));
    expect(sichtbareLaender(Bundesland.kroatien), contains(Bundesland.kroatien));
    fernKonfig.uebernehmen(FernDaten.aus({'freigabe': '9.9', 'aus': ['ausland']}));
    expect(sichtbareLaender(), containsAll([Bundesland.slowenien,
        Bundesland.tschechien, Bundesland.kroatien]));
    expect(sichtbareLaender(), isNot(contains(Bundesland.bayern)));
  });

  test('Flaggen, Lizenz-Infos und Regeln', () {
    expect(Bundesland.slowenien.flagge, '🇸🇮');
    expect(Bundesland.tschechien.flagge, '🇨🇿');
    expect(Bundesland.kroatien.flagge, '🇭🇷');
    for (final b in Bundesland.values) {
      expect(fischerkarten.where((k) => k.land == b), hasLength(1), reason: b.name);
    }
    final hecht = fischById('hecht')!;
    expect(hecht.regel(Bundesland.tschechien).hinweis, contains('prüf'));
    expect(hecht.regel(Bundesland.kroatien).unbekannt, isTrue);
    expect(Bundesland.ausName('Slowenien'), Bundesland.slowenien);
  });
}
