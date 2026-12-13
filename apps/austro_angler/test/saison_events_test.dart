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

  test('Standard-Events ohne Fern-Konfig', () {
    expect(FernDaten.aus({}).eventsStandard, isTrue);
    expect(FernDaten.aus({}).events, isNotEmpty);
    expect(FernDaten.aus({'events': []}).events, isEmpty);

    SaisonEvent ev(List<SaisonEvent> l, String titel) =>
        l.firstWhere((e) => e.titel == titel);

    // Dezember 2026: Huchen-Saison 1.12.2026–28.2.2027 läuft.
    final dez = standardEvents(DateTime(2026, 12, 13));
    final huchen = ev(dez, 'Huchen-Saison');
    expect(huchen.von, DateTime(2026, 12, 1));
    expect(huchen.bis, DateTime(2027, 2, 28));
    expect(huchen.fischId, 'huchen');
    expect(laufendeEvents(dez, DateTime(2026, 12, 13)).map((e) => e.titel),
        ['Huchen-Saison']);

    // Jänner 2027: dieselbe Huchen-Saison und Neujahrs-Fang 2027.
    final jan = standardEvents(DateTime(2027, 1, 10));
    expect(ev(jan, 'Huchen-Saison').von, DateTime(2026, 12, 1));
    final neujahr = ev(jan, 'Neujahrs-Fang');
    expect(neujahr.fischId, isNull);
    expect(neujahr.von, DateTime(2027, 1, 1));
    expect(neujahr.bis, DateTime(2027, 1, 31));
    expect(laufendeEvents(jan, DateTime(2027, 1, 10)).length, 2);

    final mai = standardEvents(DateTime(2027, 5, 3));
    final hecht = ev(mai, 'Hecht-Start');
    expect((hecht.fischId, hecht.von, hecht.bis),
        ('hecht', DateTime(2027, 5, 1), DateTime(2027, 5, 31)));
    final karpfen = ev(mai, 'Karpfen-Sommer');
    expect((karpfen.fischId, karpfen.von, karpfen.bis),
        ('karpfen', DateTime(2027, 7, 1), DateTime(2027, 8, 31)));
    expect(laufendeEvents(mai, DateTime(2027, 3, 15)), isEmpty);
    for (final e in mai) {
      expect(e.abzeichen, isNot('🏅'));
    }
    // Ein Fang an Neujahr zählt, egal welche Art.
    expect(
        eventAbzeichen(jan, [
          Fang(id: '1', fischId: 'aitel', datum: DateTime(2027, 1, 2)),
        ]).map((e) => e.titel),
        ['Neujahrs-Fang']);
  });
}
