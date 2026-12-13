import 'package:austro_angler/services/kachel_cache.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('Kachel-Nummer für Braunau', () {
    // Zoom 0: eine Kachel; Zoom 10: bekannte Werte.
    expect(kachelVon(const LatLng(48.258, 13.04), 0), (0, 0));
    expect(kachelVon(const LatLng(48.258, 13.04), 10), (549, 354));
  });

  test('Kacheln um einen Ort: wachsen mit dem Zoom, ohne doppelte', () {
    final k = kachelnUm([const LatLng(48.258, 13.04)],
        radiusKm: 3, zVon: 10, zBis: 14);
    expect(k.toSet().length, k.length);
    expect(k.where((c) => c.z == 10).length, lessThanOrEqualTo(4));
    expect(k.where((c) => c.z == 14).length,
        greaterThan(k.where((c) => c.z == 12).length));
    final begrenzt = kachelnUm([const LatLng(48.258, 13.04)],
        radiusKm: 50, zBis: 16, max: 100);
    expect(begrenzt.length, 100);
  });

  test('Vorladen nur von erlaubten Quellen', () {
    expect(vorladenErlaubt(null), isFalse);
    expect(vorladenErlaubt('https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
        isFalse);
    expect(vorladenErlaubt('https://karten.example/{z}/{x}/{y}.png'), isTrue);
    expect(
        kachelUrl('https://k.example/{z}/{x}/{y}.png',
            const TileCoordinates(1, 2, 3)),
        'https://k.example/3/1/2.png');
  });
}
