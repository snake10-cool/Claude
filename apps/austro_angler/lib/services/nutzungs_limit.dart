/// Gratis-Grenzen (nur mit Schalter `premium`, wie die Foto-Grenze in
/// `foto_limit.dart`): ohne Premium Zielfisch 3× pro Woche (ab 1.2) und
/// CSV-Export 3× pro Monat (ab 1.3). Premium: unbegrenzt.

library;

import 'zahlen.dart';

int get gratisZielfischProWoche => zahl('zielfischProWoche');
int get gratisCsvProMonat => zahl('csvProMonat');

/// Montag 0:00 der Woche von [tag].
DateTime wochenBeginn(DateTime tag) =>
    DateTime(tag.year, tag.month, tag.day - (tag.weekday - 1));

/// Nutzungen in der Kalenderwoche (Mo–So) von [jetzt].
int nutzungenInWoche(Iterable<DateTime> nutzungen, DateTime jetzt) {
  final von = wochenBeginn(jetzt);
  final bis = DateTime(von.year, von.month, von.day + 7);
  return nutzungen.where((d) => !d.isBefore(von) && d.isBefore(bis)).length;
}

/// Nutzungen im Kalendermonat von [jetzt].
int nutzungenImMonat(Iterable<DateTime> nutzungen, DateTime jetzt) => nutzungen
    .where((d) => d.year == jetzt.year && d.month == jetzt.month)
    .length;

/// Darf Zielfisch noch einmal benutzt werden?
bool zielfischErlaubt({
  required Iterable<DateTime> nutzungen,
  required DateTime jetzt,
  required bool premiumSchalter,
  required bool premium,
}) =>
    !premiumSchalter ||
    premium ||
    nutzungenInWoche(nutzungen, jetzt) < gratisZielfischProWoche;

/// Darf das Fangbuch noch einmal als CSV exportiert werden?
bool csvErlaubt({
  required Iterable<DateTime> nutzungen,
  required DateTime jetzt,
  required bool premiumSchalter,
  required bool premium,
}) =>
    !premiumSchalter ||
    premium ||
    nutzungenImMonat(nutzungen, jetzt) < gratisCsvProMonat;

/// KI-Fotoerkennung gratis 5× pro Monat, KI-Gewässerberater 3× pro Woche.
int get gratisKiFotoProMonat => zahl('kiFotoProMonat');
int get gratisKiBeraterProWoche => zahl('kiBeraterProWoche');

/// Darf die KI noch einmal eine Fischart auf einem Foto bestimmen?
bool kiFotoErlaubt({
  required Iterable<DateTime> nutzungen,
  required DateTime jetzt,
  required bool premiumSchalter,
  required bool premium,
}) =>
    !premiumSchalter ||
    premium ||
    nutzungenImMonat(nutzungen, jetzt) < gratisKiFotoProMonat;

/// Darf der KI-Gewässerberater noch einmal gefragt werden?
bool kiBeraterErlaubt({
  required Iterable<DateTime> nutzungen,
  required DateTime jetzt,
  required bool premiumSchalter,
  required bool premium,
}) =>
    !premiumSchalter ||
    premium ||
    nutzungenInWoche(nutzungen, jetzt) < gratisKiBeraterProWoche;
