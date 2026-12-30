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
  'karriere_fang': ('Karriere: Punkte pro Fang', 10),
  'karriere_laenge': ('Karriere: Punkte für eingetragene Länge', 5),
  'karriere_zurueckgesetzt': ('Karriere: Punkte fürs Zurücksetzen', 5),
  'karriere_neueArt': ('Karriere: Punkte für neue Art', 30),
  'karriere_challenge': ('Karriere: Punkte pro Wochen-Challenge', 25),
  'karriere_abzeichen': ('Karriere: Punkte pro Abzeichen', 50),
  'karriere_liveTag': ('Karriere: Punkte pro Live-Angeltag', 20),
  'karriere_pruefung': ('Karriere: Punkte für bestandene Prüfung', 100),
  'karriere_quizPunkt': ('Karriere: Punkte pro Quiz-Punkt', 5),
  'punkteBasis': ('Rangliste: Grundpunkte eines Fangs', 20),
  'tippZeichen': ('Höchste Länge eines Gewässer-Tipps (Zeichen)', 300),
  'beissPushAb': ('Beißindex-Meldung ab diesem Wert', 80),
  'kartenTage': ('Offline-Karte neu laden nach Tagen', 30),
  'seltenheitTage': ('Seltenheit merken (Tage)', 7),
  'kartenZoom': ('Karte: ab diesem Zoom keine Gruppen', 14),
  'communityGewicht': ('Gewicht der Community-Fänge bei der Häufigkeit', 25),
  'quizRunden': ('Fisch-Quiz: Runden', 10),
  'pruefungAnzahl': ('Prüfungsmodus: Fragen', 25),
  'pruefungMinuten': ('Prüfungsmodus: Minuten', 15),
  'videoMB': ('Video: höchste Größe in MB', 3),
  'gratisKoeder': ('Gratis-Köder ohne Premium-Hinweis', 10),
};

/// Geänderte Werte aus der Fern-Konfig.
final zahlenAenderungen = <String, int>{};

int zahl(String schluessel) {
  final z = zahlenAenderungen[schluessel];
  return z != null && z > 0 ? z : zahlenStandard[schluessel]!.$2;
}
