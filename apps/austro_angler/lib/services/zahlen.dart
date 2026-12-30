/// Zahlenwerte, die der Admin aus der Ferne ändern kann.
/// Schlüssel → (Beschreibung, Standard).
const zahlenStandard = <String, (String, int)>{
  'fotosProMonat': ('Gratis-Fänge mit Foto pro Monat (mit Abo)', 10),
  'faengeProTag': ('Gezählte Fänge pro Tag in der Punkte-Rangliste', 10),
  'zielfischProWoche': ('Gratis Zielfisch-Modus pro Woche (mit Abo)', 3),
  'csvProMonat': ('Gratis CSV-Export pro Monat (mit Abo)', 3),
  'kiFotoProMonat': ('Gratis KI-Fotoerkennung pro Monat (mit Abo)', 5),
  'kiBeraterProWoche': ('Gratis KI-Berater pro Woche (mit Abo)', 3),
  'rueckblickAbFaenge': ('Jahresrückblick ab so vielen Fängen', 3),
  'videoSekunden': ('Maximale Video-Länge in Sekunden', 10),
  'pruefungsFragen': ('Prüfungsfragen pro Runde', 10),
};

/// Geänderte Werte aus der Fern-Konfig.
final zahlenAenderungen = <String, int>{};

int zahl(String schluessel) {
  final z = zahlenAenderungen[schluessel];
  return z != null && z > 0 ? z : zahlenStandard[schluessel]!.$2;
}
