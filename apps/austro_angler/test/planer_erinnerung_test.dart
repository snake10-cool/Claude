import 'package:austro_angler/services/angelplaner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Angelplaner erinnert am Vorabend um 20 Uhr', () {
    final tag = DateTime(2026, 12, 18);
    expect(planerErinnerungsZeit(tag, 7, DateTime(2026, 12, 13, 10)),
        DateTime(2026, 12, 17, 20));
    // Vorabend schon vorbei → eine Stunde vor dem Beißfenster.
    expect(planerErinnerungsZeit(tag, 7, DateTime(2026, 12, 17, 21)),
        DateTime(2026, 12, 18, 6));
    // Auch das vorbei → gleich.
    final spaet = DateTime(2026, 12, 18, 9);
    expect(planerErinnerungsZeit(tag, 7, spaet),
        spaet.add(const Duration(minutes: 1)));
  });
}
