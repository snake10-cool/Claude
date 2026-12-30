import 'zahlen.dart';
import 'dart:math';

/// Fasst nahe Punkte der Karte zu Gruppen zusammen, damit beim Herauszoomen
/// nicht Hunderte Pins übereinander liegen (das macht die Karte langsam).
///
/// Die Welt wird in feste Kacheln geteilt, die am Bildschirm immer gleich
/// groß sind. Beim Verschieben bleiben die Gruppen deshalb gleich.
class KartenGruppe<T> {
  KartenGruppe(this.id, this.punkte, this.lat, this.lon);

  /// Bleibt gleich, solange sich Zoom und Inhalt der Kachel nicht ändern.
  final String id;
  final List<T> punkte;
  final double lat;
  final double lon;

  bool get einzeln => punkte.length == 1;
}

/// Kachelgröße am Bildschirm.
const _kachel = 80.0;

/// Ab diesem Zoom wird nichts mehr zusammengefasst.
int get zoomOhneGruppen => zahl('kartenZoom');

double _x(double lon, double welt) => (lon + 180) / 360 * welt;

double _y(double lat, double welt) {
  final s = sin(lat.clamp(-85.0, 85.0) * pi / 180);
  return (0.5 - log((1 + s) / (1 - s)) / (4 * pi)) * welt;
}

List<KartenGruppe<T>> kartenGruppen<T>(
  Iterable<T> alle, {
  required (double, double) Function(T) ort,
  required double zoom,
  required double sued,
  required double west,
  required double nord,
  required double ost,
}) {
  // Nur ganze Zoomstufen, sonst springen die Gruppen bei jedem Wischen.
  final stufe = zoom.round();
  final welt = 256 * pow(2, stufe).toDouble();
  int kx(double lon) => _x(lon, welt) ~/ _kachel;
  int ky(double lat) => _y(lat, welt) ~/ _kachel;
  final x0 = kx(west), x1 = kx(ost), y0 = ky(nord), y1 = ky(sued);

  // Immer ganze Kacheln zählen, auch wenn sie über den Rand ragen: So ändert
  // sich die Zahl beim Verschieben nicht.
  final kacheln = <(int, int), List<T>>{};
  for (final p in alle) {
    final (lat, lon) = ort(p);
    final x = kx(lon), y = ky(lat);
    if (x < x0 || x > x1 || y < y0 || y > y1) continue;
    kacheln.putIfAbsent((x, y), () => []).add(p);
  }

  return [
    for (final MapEntry(key: (x, y), value: liste) in kacheln.entries)
      if (stufe >= zoomOhneGruppen || liste.length == 1)
        for (final p in liste)
          KartenGruppe('', [p], ort(p).$1, ort(p).$2)
      else
        KartenGruppe(
          'g$stufe/$x/$y/${liste.length}',
          liste,
          liste.fold(0.0, (s, p) => s + ort(p).$1) / liste.length,
          liste.fold(0.0, (s, p) => s + ort(p).$2) / liste.length,
        ),
  ];
}
