import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

import '../models/bundesland.dart';
import 'fern_konfig.dart';
import '../i18n/sprache.dart';

/// Umwelt-Meldungen (ab 1.5, Schalter `umwelt`).
enum UmweltArt {
  fischsterben('🐟', 'Fischsterben'),
  verschmutzung('🛢️', 'Verschmutzung'),
  invasiv('🦀', 'Invasive Art'),
  sonstiges('⚠️', 'Sonstiges');

  const UmweltArt(this.symbol, this.titel);

  final String symbol;
  final String titel;
}

/// Kontakt einer Behörde/eines Verbands für ein Land. Kommt aus der
/// Fern-Konfig, damit nur geprüfte Adressen verwendet werden:
/// ```
/// umweltKontakte: {
///   'Oberösterreich': {name: '…', email: '…', telefon: '…'},
/// }
/// ```
typedef UmweltKontakt = ({String name, String? email, String? telefon});

UmweltKontakt? umweltKontakt(Bundesland land, [Map<String, dynamic>? roh]) {
  final k = (roh ?? fernKonfig.daten.roh)['umweltKontakte'];
  if (k is! Map) return null;
  final e = k[land.name];
  if (e is! Map) return null;
  String? feld(String f) {
    final v = e[f];
    return v is String && v.trim().isNotEmpty ? v.trim() : null;
  }

  final email = feld('email');
  final telefon = feld('telefon');
  if (email == null && telefon == null) return null;
  final gueltig = email != null && RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  return (
    name: feld('name') ?? '',
    email: gueltig ? email : null,
    telefon: telefon,
  );
}

/// Notrufnummern bei akuter Gefahr (Ölfilm, Fischsterben im Gang).
String notruf(Bundesland land) => land.staat == 'AT'
    ? 'Feuerwehr 122 · Polizei 133 · Euro-Notruf 112'
    : 'Notruf 112';

/// Wer allgemein zuständig ist, wenn kein geprüfter Kontakt hinterlegt ist.
String zustaendigAllgemein(Bundesland land) => switch (land.staat) {
      'AT' => 'die Bezirkshauptmannschaft bzw. den Magistrat (Gewässeraufsicht) '
          'oder den Landesfischereiverband',
      'DE' => 'das Landratsamt (Untere Wasserbehörde) oder die '
          'Fischereifachberatung des Bezirks',
      _ => 'die Gemeinde oder die zuständige Landesbehörde',
    };

/// Betreff und Text der vorbefüllten E-Mail an die Behörde.
(String, String) umweltMail({
  required UmweltArt art,
  required String text,
  required Bundesland land,
  String gewaesser = '',
  LatLng? ort,
  DateTime? zeit,
}) {
  final z = zeit ?? DateTime.now();
  final betreff = trx('Umwelt-Meldung: {}{}',
      [art.titel, gewaesser.isEmpty ? '' : ' – $gewaesser']);
  final zeilen = [
    tr('Sehr geehrte Damen und Herren,'),
    '',
    trx('ich möchte folgende Beobachtung melden ({}):', [art.titel]),
    '',
    text.trim(),
    '',
    if (gewaesser.isNotEmpty) trx('Gewässer: {}', [gewaesser]),
    trx('Bundesland: {}', [land.name]),
    if (ort != null)
      trx('Ort: {}, {} (https://www.google.com/maps?q={},{})', [
        ort.latitude.toStringAsFixed(5),
        ort.longitude.toStringAsFixed(5),
        ort.latitude.toStringAsFixed(5),
        ort.longitude.toStringAsFixed(5),
      ]),
    trx('Beobachtet: {}.{}.{} {}:{}', [
      z.day,
      z.month,
      z.year,
      z.hour,
      z.minute.toString().padLeft(2, '0'),
    ]),
    '',
    tr('Mit freundlichen Grüßen'),
  ];
  return (betreff, zeilen.join('\n'));
}

/// mailto-Link; ohne Empfänger trägt man ihn im Mailprogramm selbst ein.
Uri mailtoLink(String? an, String betreff, String text) => Uri(
      scheme: 'mailto',
      path: an ?? '',
      query: 'subject=${Uri.encodeComponent(betreff)}'
          '&body=${Uri.encodeComponent(text)}',
    );

/// Speichert die Meldung in `umwelt_meldungen` (nur der Admin liest).
Future<void> umweltMelden({
  required String uid,
  required String nutzerName,
  required UmweltArt art,
  required String text,
  required Bundesland land,
  String gewaesser = '',
  LatLng? ort,
  String? fotoBase64,
}) =>
    FirebaseFirestore.instance.collection('umwelt_meldungen').add({
      'uid': uid,
      'nutzerName': nutzerName,
      'art': art.name,
      'text': text.trim(),
      'bundesland': land.name,
      'gewaesser': gewaesser,
      if (ort != null) 'lat': ort.latitude,
      if (ort != null) 'lon': ort.longitude,
      'foto': ?fotoBase64,
      'erstellt': FieldValue.serverTimestamp(),
    });
