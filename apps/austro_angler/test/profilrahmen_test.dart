import 'package:austro_angler/services/profilrahmen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Titel mit und ohne Fischart', () {
    expect(rahmenTitelText('2027-03'), 'Top 10 März');
    expect(rahmenTitelText('2027-03', fischName: 'Hecht'), 'Hecht-König März');
  });

  test('Nur Top 10 des letzten vergebenen Monats', () {
    final r = rahmenAus({
      'themen': {
        '2027-03': {'fischId': 'hecht', 'emoji': '🌱'},
      },
      'ergebnisse': {
        '2027-02': {
          'sieger': [
            {'uid': 'alt', 'platz': 1},
          ],
        },
        '2027-03': {
          'sieger': [
            {'uid': 'a', 'platz': 1},
            {'uid': 'b', 'platz': 5},
            {'uid': 'c', 'platz': 8},
            {'uid': 'd', 'platz': 11},
            'kaputt',
            {'platz': 2},
          ],
        },
      },
    }, fischName: (id) => id == 'hecht' ? 'Hecht' : null);
    expect(r.keys, unorderedEquals(['a', 'b', 'c']));
    expect(r['a']!.titel, 'Hecht-König März');
    expect(r['a']!.art, RahmenArt.gold);
    expect(r['a']!.golden, isTrue);
    expect(r['b']!.art, RahmenArt.silber);
    expect(r['c']!.art, RahmenArt.bronze);
    expect(r['a']!.emoji, '🌱');
  });

  test('Leere oder kaputte Daten', () {
    expect(rahmenAus(null), isEmpty);
    expect(rahmenAus({'ergebnisse': 'x'}), isEmpty);
    expect(rahmenAus({'ergebnisse': {'2027-01': {'sieger': [{'uid': 'a', 'platz': 1}]}}})['a']!.titel,
        'Top 10 Jänner');
  });
}
