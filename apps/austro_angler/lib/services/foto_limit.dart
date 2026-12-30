import 'zahlen.dart';
import '../models/fang.dart';

/// Gratis-Grenze für Fotos (ab 1.1, nur mit Schalter `premium`): Ohne
/// Premium höchstens [gratisFotosProMonat] Fänge mit Foto pro Kalendermonat
/// (Monat des Fangdatums). Premium: unbegrenzt.
int get gratisFotosProMonat => zahl('fotosProMonat');

/// Fänge mit Foto im Kalendermonat von [monat]; [ohneId] zählt nicht mit
/// (der Fang, der gerade bearbeitet wird).
int fotoFaengeImMonat(Iterable<Fang> faenge, DateTime monat,
        {String? ohneId}) =>
    faenge
        .where((f) =>
            f.hatFoto &&
            f.id != ohneId &&
            f.datum.year == monat.year &&
            f.datum.month == monat.month)
        .length;

/// Darf zu einem Fang vom [datum] noch ein neues Foto dazu?
/// Ist der Schalter `premium` aus ([premiumSchalter] false) oder hat man
/// Premium, gibt es kein Limit.
bool fotoErlaubt({
  required Iterable<Fang> faenge,
  required DateTime datum,
  String? fangId,
  required bool premiumSchalter,
  required bool premium,
}) =>
    !premiumSchalter ||
    premium ||
    fotoFaengeImMonat(faenge, datum, ohneId: fangId) < gratisFotosProMonat;
