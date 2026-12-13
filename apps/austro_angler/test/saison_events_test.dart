import 'package:austro_angler/models/fang.dart';
import 'package:austro_angler/services/fern_konfig.dart';
import 'package:austro_angler/services/saison_events.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Events tolerant lesen', () {
    final d = FernDaten.aus({
      'events': [
        {
          'id': 'huchen',
          'titel': 'Huchen-Saison',
          'fischId': 'huchen',
          'von': '2027-02-01',
          'bis': '28.2.2027',
          'abzeichen': '🐉',
        },
        {'id': 'kaputt', 'titel': 'X', 'von': '2027-13-01', 'bis': '2027-02-01'},
        {'id': 'verkehrt', 'titel': 'X', 'von': '2027-03-01', 'bis': '2027-02-01'},
        'muell',
        {'id': 'alle', 'titel': 'Frühjahr', 'von': '2027-03-01', 'bis': '2027-03-31'},
      ],
    });
    expect(d.events.map((e) => e.id), ['huchen', 'alle']);
    expect(d.events.first.abzeichen, '🐉');
    expect(d.events.last.abzeichen, '🏅');
    expect(d.events.last.fischId, isNull);
    expect(FernDaten.aus({'events': 'x'}).events, isEmpty);
  });

  test('Laufend und Abzeichen', () {
    final e = SaisonEvent(
        id: 'h',
        titel: 'Huchen-Saison',
        fischId: 'huchen',
        von: DateTime(2027, 2, 1),
        bis: DateTime(2027, 2, 28));
    expect(e.laeuft(DateTime(2027, 2, 28, 23, 59)), isTrue);
    expect(e.laeuft(DateTime(2027, 3, 1)), isFalse);
    expect(laufendeEvents([e], DateTime(2027, 1, 31)), isEmpty);
    final passend =
        Fang(id: '1', fischId: 'huchen', datum: DateTime(2027, 2, 10));
    final andereArt =
        Fang(id: '2', fischId: 'hecht', datum: DateTime(2027, 2, 10));
    final zuSpaet =
        Fang(id: '3', fischId: 'huchen', datum: DateTime(2027, 3, 1));
    expect(eventAbzeichen([e], [andereArt, zuSpaet]), isEmpty);
    expect(eventAbzeichen([e], [passend]), [e]);
    expect(SaisonEvent.aus(e.json)!.bis, e.bis);
  });
}
