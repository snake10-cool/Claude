import 'zahlen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fang.dart';

/// Tipps von Anglern zu einem Gewässer (ab 1.3). Der Admin prüft jeden Tipp;
/// sichtbar sind nur freigegebene (Firestore `gewaesser_tipps`).
enum TippStatus {
  offen('⏳', 'wird geprüft'),
  freigegeben('✅', 'freigegeben'),
  abgelehnt('✖', 'abgelehnt');

  const TippStatus(this.symbol, this.text);
  final String symbol;
  final String text;

  static TippStatus aus(Object? s) =>
      values.firstWhere((t) => t.name == s, orElse: () => offen);
}

int get tippMaxLaenge => zahl('tippZeichen');

/// Gewässername ohne Zusatz in Klammern, klein und ohne Leerzeichen am Rand –
/// so vergleichen auch die Firestore-Regeln (`split(' [(]')[0]`).
String gewaesserSchluessel(String name) =>
    name.toLowerCase().split(' (').first.trim();

/// Tipps schreiben darf nur, wer an diesem Gewässer schon einen Fang
/// eingetragen hat (ab 1.3). Liefert diesen Fang oder null.
Fang? fangAmGewaesser(Iterable<Fang> faenge, String gewaesserName) {
  final ziel = gewaesserSchluessel(gewaesserName);
  if (ziel.isEmpty) return null;
  for (final f in faenge) {
    if (f.gewaesser.length <= 100 && gewaesserSchluessel(f.gewaesser) == ziel) {
      return f;
    }
  }
  return null;
}

class GewaesserTipp {
  GewaesserTipp({
    required this.id,
    required this.uid,
    required this.nutzerName,
    required this.gewaesserId,
    required this.gewaesserName,
    required this.text,
    required this.status,
    this.erstellt,
  });

  factory GewaesserTipp.json(String id, Map<String, dynamic> d) =>
      GewaesserTipp(
        id: id,
        uid: d['uid'] as String? ?? '',
        nutzerName: d['nutzerName'] as String? ?? '',
        gewaesserId: d['gewaesserId'] as String? ?? '',
        gewaesserName: d['gewaesserName'] as String? ?? '',
        text: d['text'] as String? ?? '',
        status: TippStatus.aus(d['status']),
        erstellt: (d['erstellt'] as Timestamp?)?.toDate(),
      );

  final String id;
  final String uid;
  final String nutzerName;
  final String gewaesserId;
  final String gewaesserName;
  final String text;
  final TippStatus status;
  final DateTime? erstellt;
}

/// Prüft einen neuen Tipp – gibt den Fehler zurück oder null.
String? tippFehler(String text) {
  final t = text.trim();
  if (t.length < 10) return 'Bitte etwas ausführlicher (mind. 10 Zeichen).';
  if (t.length > tippMaxLaenge) {
    return 'Höchstens $tippMaxLaenge Zeichen.';
  }
  // Koordinaten verraten Hotspots – nicht erlaubt.
  if (RegExp(r'\d{1,2}[.,]\d{3,}\s*[,;/ ]\s*\d{1,3}[.,]\d{3,}').hasMatch(t)) {
    return 'Bitte keine Koordinaten – keine Hotspots verraten.';
  }
  return null;
}

/// Neueste zuerst.
List<GewaesserTipp> _sortiert(Iterable<GewaesserTipp> t) => t.toList()
  ..sort((a, b) => (b.erstellt ?? DateTime(2100))
      .compareTo(a.erstellt ?? DateTime(2100)));

class GewaesserTippsDienst {
  GewaesserTippsDienst._();
  static final instanz = GewaesserTippsDienst._();

  CollectionReference<Map<String, dynamic>> get _tipps =>
      FirebaseFirestore.instance.collection('gewaesser_tipps');

  List<GewaesserTipp> _liste(QuerySnapshot<Map<String, dynamic>> s) =>
      _sortiert([for (final d in s.docs) GewaesserTipp.json(d.id, d.data())]);

  /// Freigegebene Tipps eines Gewässers (für alle).
  Stream<List<GewaesserTipp>> freigegeben(String gewaesserId) => _tipps
      .where('gewaesserId', isEqualTo: gewaesserId)
      .where('status', isEqualTo: TippStatus.freigegeben.name)
      .limit(50)
      .snapshots()
      .map(_liste);

  /// Eigene Tipps zu einem Gewässer (auch offene und abgelehnte).
  Stream<List<GewaesserTipp>> eigene(String uid, String gewaesserId) => _tipps
      .where('uid', isEqualTo: uid)
      .where('gewaesserId', isEqualTo: gewaesserId)
      .snapshots()
      .map(_liste);

  /// Nur Admin: Tipps nach Status.
  Stream<List<GewaesserTipp>> nachStatus(TippStatus s) => _tipps
      .where('status', isEqualTo: s.name)
      .limit(200)
      .snapshots()
      .map(_liste);

  Future<void> senden({
    required String uid,
    required String nutzerName,
    required String gewaesserId,
    required String gewaesserName,
    required String text,
    required Fang nachweis,
  }) =>
      _tipps.add({
        'uid': uid,
        // Fang an diesem Gewässer – die Regeln prüfen, dass es ihn gibt.
        'fangId': nachweis.id,
        'fangOeffentlich': nachweis.oeffentlich,
        'nutzerName': nutzerName,
        'gewaesserId': gewaesserId,
        'gewaesserName': gewaesserName.length > 200
            ? gewaesserName.substring(0, 200)
            : gewaesserName,
        'text': text.trim(),
        'status': TippStatus.offen.name,
        'erstellt': FieldValue.serverTimestamp(),
      });

  /// Nur Admin.
  Future<void> statusSetzen(String id, TippStatus s) =>
      _tipps.doc(id).update({'status': s.name});

  Future<void> loeschen(String id) => _tipps.doc(id).delete();

  /// Beim Konto-Löschen: alle eigenen Tipps.
  Future<void> alleLoeschen(String uid) async {
    final s = await _tipps.where('uid', isEqualTo: uid).get();
    for (final d in s.docs) {
      await d.reference.delete();
    }
  }
}

final gewaesserTipps = GewaesserTippsDienst.instanz;
