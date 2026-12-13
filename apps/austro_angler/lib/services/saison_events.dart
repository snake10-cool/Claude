import '../models/fang.dart';

/// Zeitlich begrenztes Event, z. B. „Huchen-Saison“ (ab 1.1).
///
/// Der Admin legt Events in `konfig/app` (Feld `events`) an:
/// ```
/// events: [{id: 'huchen-2027', titel: 'Huchen-Saison', fischId: 'huchen',
///           von: '2027-02-01', bis: '2027-02-28', abzeichen: '🐉',
///           text: 'Wer fängt den ersten Huchen?'}]
/// ```
/// Wer im Zeitraum einen passenden Fang teilt, bekommt das Abzeichen.
class SaisonEvent {
  const SaisonEvent({
    required this.id,
    required this.titel,
    required this.von,
    required this.bis,
    this.fischId,
    this.abzeichen = '🏅',
    this.text = '',
  });

  final String id;
  final String titel;

  /// Fischart, die zählt; `null` = jeder Fang.
  final String? fischId;

  /// Erster und letzter Tag (beide einschließlich).
  final DateTime von;
  final DateTime bis;
  final String abzeichen;
  final String text;

  bool laeuft(DateTime jetzt) =>
      !jetzt.isBefore(von) && jetzt.isBefore(_ende);

  DateTime get _ende => DateTime(bis.year, bis.month, bis.day + 1);

  /// Zählt der Fang für das Event?
  bool passt(Fang f) =>
      (fischId == null || f.fischId == fischId) &&
      !f.datum.isBefore(von) &&
      f.datum.isBefore(_ende);

  Map<String, Object> get json => {
        'id': id,
        'titel': titel,
        'fischId': ?fischId,
        'von': _datum(von),
        'bis': _datum(bis),
        'abzeichen': abzeichen,
        if (text.isNotEmpty) 'text': text,
      };

  static String _datum(DateTime d) => '${d.year}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  /// Liest die Liste tolerant: Kaputte Einträge werden übersprungen.
  static List<SaisonEvent> liste(Object? daten) => [
        if (daten is List)
          for (final e in daten)
            if (e is Map) ?aus(e),
      ];

  static SaisonEvent? aus(Map e) {
    final id = _text(e['id']);
    final titel = _text(e['titel']);
    final von = datumLesen(e['von']), bis = datumLesen(e['bis']);
    if (id == null || titel == null || von == null || bis == null) return null;
    if (bis.isBefore(von)) return null;
    return SaisonEvent(
      id: id,
      titel: titel,
      fischId: _text(e['fischId']),
      von: von,
      bis: bis,
      abzeichen: _text(e['abzeichen']) ?? '🏅',
      text: _text(e['text']) ?? '',
    );
  }

  static String? _text(Object? v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  /// „2027-02-01“, „1.2.2027“ oder ein Firestore-Timestamp (hat `toDate`).
  static DateTime? datumLesen(Object? v) {
    if (v is DateTime) return DateTime(v.year, v.month, v.day);
    if (v is! String) {
      try {
        final d = (v as dynamic)?.toDate();
        if (d is DateTime) return DateTime(d.year, d.month, d.day);
      } catch (_) {}
      return null;
    }
    final t = v.trim();
    final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(t);
    final de = RegExp(r'^(\d{1,2})\.(\d{1,2})\.(\d{4})$').firstMatch(t);
    final (j, m, tag) = iso != null
        ? (iso[1]!, iso[2]!, iso[3]!)
        : de != null
            ? (de[3]!, de[2]!, de[1]!)
            : ('', '', '');
    if (j.isEmpty) return null;
    final jahr = int.parse(j), monat = int.parse(m), tg = int.parse(tag);
    if (monat < 1 || monat > 12 || tg < 1 || tg > 31) return null;
    final d = DateTime(jahr, monat, tg);
    return d.month == monat ? d : null; // z. B. 31.2. ablehnen
  }
}

/// Events, die gerade laufen.
List<SaisonEvent> laufendeEvents(List<SaisonEvent> events, DateTime jetzt) =>
    [for (final e in events) if (e.laeuft(jetzt)) e];

/// Abzeichen aus Events, für die es einen passenden Fang gibt.
List<SaisonEvent> eventAbzeichen(List<SaisonEvent> events, List<Fang> faenge) =>
    [for (final e in events) if (faenge.any(e.passt)) e];

/// Eingebaute Saison-Events, solange die Fern-Konfig kein Feld `events` hat.
/// Jahr ist jeweils das aktuelle; die Huchen-Saison läuft über den
/// Jahreswechsel (im Dezember bis Ende Februar des nächsten Jahres, sonst
/// die Saison, die im Dezember des Vorjahres begonnen hat).
List<SaisonEvent> standardEvents(DateTime jetzt) {
  final j = jetzt.year;
  final huchenJahr = jetzt.month == 12 ? j : j - 1;
  return [
    SaisonEvent(
      id: 'neujahr-$j',
      titel: 'Neujahrs-Fang',
      von: DateTime(j, 1, 1),
      bis: DateTime(j, 1, 31),
      abzeichen: '🎆',
      text: 'Starte das Angeljahr mit einem Fang!',
    ),
    SaisonEvent(
      id: 'huchen-$huchenJahr',
      titel: 'Huchen-Saison',
      fischId: 'huchen',
      von: DateTime(huchenJahr, 12, 1),
      bis: DateTime(huchenJahr + 1, 2, 28),
      abzeichen: '🐉',
      text: 'Der König der Donau – wer fängt einen Huchen?',
    ),
    SaisonEvent(
      id: 'hecht-$j',
      titel: 'Hecht-Start',
      fischId: 'hecht',
      von: DateTime(j, 5, 1),
      bis: DateTime(j, 5, 31),
      abzeichen: '🐊',
      text: 'Die Hecht-Schonzeit ist vielerorts vorbei.',
    ),
    SaisonEvent(
      id: 'karpfen-$j',
      titel: 'Karpfen-Sommer',
      fischId: 'karpfen',
      von: DateTime(j, 7, 1),
      bis: DateTime(j, 8, 31),
      abzeichen: '☀️',
      text: 'Warme Nächte, dicke Karpfen.',
    ),
  ]..sort((a, b) => a.von.compareTo(b.von));
}
