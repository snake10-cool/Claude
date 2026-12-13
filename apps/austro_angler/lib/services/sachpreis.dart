import 'package:cloud_firestore/cloud_firestore.dart';

/// Adresse für den Versand eines Sachpreises (ab 1.1).
///
/// Gespeichert in `adressen/{uid}` – lesen und schreiben nur der Besitzer,
/// lesen auch der Admin (siehe firestore.rules). Nach dem Versand löscht
/// der Admin die Adresse.
class Adresse {
  const Adresse({
    required this.name,
    required this.strasse,
    required this.plz,
    required this.ort,
    this.land = 'Österreich',
    this.monat = '',
    this.preis = '',
    this.erstellt,
  });

  factory Adresse.json(Map<String, dynamic> d) => Adresse(
        name: d['name'] as String? ?? '',
        strasse: d['strasse'] as String? ?? '',
        plz: d['plz'] as String? ?? '',
        ort: d['ort'] as String? ?? '',
        land: d['land'] as String? ?? '',
        monat: d['monat'] as String? ?? '',
        preis: d['preis'] as String? ?? '',
        erstellt: (d['erstellt'] as Timestamp?)?.toDate(),
      );

  final String name;
  final String strasse;
  final String plz;
  final String ort;
  final String land;

  /// Monat des Gewinns (yyyy-mm) und der Preis, für den Versand.
  final String monat;
  final String preis;
  final DateTime? erstellt;

  Map<String, Object> get json => {
        'name': name.trim(),
        'strasse': strasse.trim(),
        'plz': plz.trim(),
        'ort': ort.trim(),
        'land': land.trim(),
        'monat': monat,
        'preis': preis,
        'erstellt': FieldValue.serverTimestamp(),
      };

  /// Für Etiketten: mehrzeilig.
  String get etikett => [name, strasse, '$plz $ort', land]
      .where((z) => z.trim().isNotEmpty)
      .join('\n');
}

/// Prüft die Eingaben. Gibt den ersten Fehler zurück (oder null).
String? adresseFehler(Adresse a) {
  if (a.name.trim().length < 3) return 'Bitte Vor- und Nachnamen eingeben.';
  if (a.strasse.trim().length < 3) return 'Bitte Straße und Hausnummer eingeben.';
  if (!RegExp(r'^[A-Za-z0-9 -]{4,10}$').hasMatch(a.plz.trim())) {
    return 'Bitte eine gültige Postleitzahl eingeben.';
  }
  if (a.ort.trim().length < 2) return 'Bitte den Ort eingeben.';
  if (a.land.trim().length < 2) return 'Bitte das Land eingeben.';
  for (final t in [a.name, a.strasse, a.ort, a.land]) {
    if (t.length > 100) return 'Eine Angabe ist zu lang (max. 100 Zeichen).';
  }
  return null;
}

class SachpreisDienst {
  SachpreisDienst._();
  static final instanz = SachpreisDienst._();

  CollectionReference<Map<String, dynamic>> get _adressen =>
      FirebaseFirestore.instance.collection('adressen');

  Future<Adresse?> laden(String uid) async {
    final d = await _adressen.doc(uid).get();
    return d.exists ? Adresse.json(d.data()!) : null;
  }

  Future<void> speichern(String uid, Adresse a) =>
      _adressen.doc(uid).set(a.json);

  Future<void> loeschen(String uid) => _adressen.doc(uid).delete();

  /// Nur Admin: alle eingegangenen Adressen (uid → Adresse).
  Future<Map<String, Adresse>> alle() async {
    final s = await _adressen.get();
    return {for (final d in s.docs) d.id: Adresse.json(d.data())};
  }
}

final sachpreisDienst = SachpreisDienst.instanz;
