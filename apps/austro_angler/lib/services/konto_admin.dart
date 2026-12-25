import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import '../models/fang.dart';

/// Ein Konto, wie der Admin es sieht. [email] und [letzteAnmeldung] gibt es
/// nur, wenn die Cloud Function `kontoAdmin` hochgeladen ist.
class KontoInfo {
  KontoInfo({
    required this.uid,
    required this.name,
    this.verein = '',
    this.erstellt,
    this.email,
    this.letzteAnmeldung,
  });

  final String uid;
  final String name;
  final String verein;
  final DateTime? erstellt;
  final String? email;
  final DateTime? letzteAnmeldung;

  bool passt(String suche) {
    final s = suche.trim().toLowerCase();
    if (s.isEmpty) return true;
    return name.toLowerCase().contains(s) ||
        (email?.toLowerCase().contains(s) ?? false) ||
        verein.toLowerCase().contains(s) ||
        uid.toLowerCase() == s;
  }
}

class KontoAdminFehler implements Exception {
  KontoAdminFehler(this.text);
  final String text;
  @override
  String toString() => text;
}

/// Konten verwalten (nur Admin – die Firestore-Regeln und die Cloud
/// Function prüfen das noch einmal).
class KontoAdmin {
  KontoAdmin._();
  static final instanz = KontoAdmin._();

  static const _adresse =
      'https://europe-west3-austro-angler-202495bd.cloudfunctions.net/kontoAdmin';

  final _db = FirebaseFirestore.instance;

  /// true, sobald die Cloud Function geantwortet hat.
  bool mitFunktion = false;

  Future<Map<String, dynamic>> _rufen(Map<String, Object?> body) async {
    final nutzer = FirebaseAuth.instance.currentUser;
    if (nutzer == null) throw KontoAdminFehler('Nicht angemeldet.');
    final token = await nutzer.getIdToken();
    final antwort = await http
        .post(
          Uri.parse(_adresse),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 60));
    if (antwort.statusCode == 404) {
      throw KontoAdminFehler('Die Cloud Function „kontoAdmin“ ist noch nicht '
          'hochgeladen (siehe functions/README.md).');
    }
    final daten = jsonDecode(antwort.body);
    if (antwort.statusCode != 200 || daten is! Map<String, dynamic>) {
      throw KontoAdminFehler(daten is Map && daten['fehler'] is String
          ? daten['fehler'] as String
          : 'Fehler ${antwort.statusCode}');
    }
    return daten;
  }

  /// Alle Konten. Mit Cloud Function inklusive E-Mail und letzter Anmeldung,
  /// sonst nur die öffentlichen Profile.
  Future<List<KontoInfo>> liste() async {
    try {
      final d = await _rufen({'aktion': 'liste'});
      mitFunktion = true;
      return [
        for (final k in (d['konten'] as List? ?? const []))
          if (k is Map && k['uid'] is String)
            KontoInfo(
              uid: k['uid'] as String,
              name: k['name'] as String? ?? '',
              verein: k['verein'] as String? ?? '',
              email: k['email'] as String?,
              erstellt: _zeit(k['erstellt']),
              letzteAnmeldung: _zeit(k['letzteAnmeldung']),
            ),
      ]..sort(_neuesteZuerst);
    } catch (_) {
      mitFunktion = false;
    }
    final s = await _db.collection('nutzer').limit(2000).get();
    return [
      for (final d in s.docs)
        KontoInfo(
          uid: d.id,
          name: d.data()['name'] as String? ?? '',
          verein: d.data()['verein'] as String? ?? '',
          erstellt: (d.data()['erstellt'] as Timestamp?)?.toDate(),
        ),
    ]..sort(_neuesteZuerst);
  }

  static int _neuesteZuerst(KontoInfo a, KontoInfo b) =>
      (b.erstellt ?? DateTime(2000)).compareTo(a.erstellt ?? DateTime(2000));

  static DateTime? _zeit(Object? v) =>
      v is String ? DateTime.tryParse(v) : null;

  /// Gesperrte Konten (UID → Grund).
  Stream<Map<String, String>> gesperrte() =>
      _db.collection('gesperrt').snapshots().map((s) => {
            for (final d in s.docs) d.id: d.data()['grund'] as String? ?? '',
          });

  Future<void> sperren(String uid, {required bool an, String grund = ''}) =>
      an
          ? _db.doc('gesperrt/$uid').set({
              'grund': grund.trim(),
              'seit': FieldValue.serverTimestamp(),
            })
          : _db.doc('gesperrt/$uid').delete();

  Future<int> anzahlFaenge(String uid) async {
    final s =
        await _db.collection('faenge').where('uid', isEqualTo: uid).count().get();
    return s.count ?? 0;
  }

  /// Ändert den Nutzernamen; vergebene Namen werden abgelehnt.
  Future<void> nameAendern(String uid, String alt, String neu) async {
    if (!RegExp(r'^[a-z0-9_.]{3,20}$').hasMatch(neu)) {
      throw KontoAdminFehler('Ungültiger Name.');
    }
    if ((await _db.doc('namen/$neu').get()).exists) {
      throw KontoAdminFehler('Name ist schon vergeben.');
    }
    final b = _db.batch()
      ..update(_db.doc('nutzer/$uid'), {'name': neu})
      ..set(_db.doc('namen/$neu'), {'uid': uid});
    if (alt.isNotEmpty) b.delete(_db.doc('namen/$alt'));
    await b.commit();
  }

  /// Alle Fänge aller Konten (öffentlich oder privat), neueste zuerst.
  Future<List<Fang>> alleFaenge({required bool privat}) async {
    final Query<Map<String, dynamic>> q = privat
        ? _db.collectionGroup('privat').limit(1000)
        : _db.collection('faenge').orderBy('datum', descending: true).limit(1000);
    final s = await q.get();
    return [
      for (final d in s.docs) Fang.fromFirestore(d, oeffentlich: !privat)
    ]..sort((a, b) => b.datum.compareTo(a.datum));
  }

  /// Ändert die Angaben eines Fangs, egal ob öffentlich oder privat.
  Future<void> einenFangAendern(Fang f, Map<String, Object?> felder) => _db
      .doc(f.oeffentlich
          ? 'faenge/${f.id}'
          : 'nutzer/${f.uid}/privat/${f.id}')
      .update(felder);

  /// Der gewählte Fangort eines Fangs, falls vorhanden.
  Future<String?> fangort(Fang f) async {
    final d = (await _db.doc('nutzer/${f.uid}/fangorte/${f.id}').get()).data();
    return d == null ? null : '${d['lat']}, ${d['lng']}';
  }

  /// Setzt einen anstößigen Namen auf „angler_xxxxxx“ zurück.
  Future<String> nameZuruecksetzen(String uid, String alterName) async {
    final neu = 'angler_${uid.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '').padRight(6, '0').substring(0, 6)}';
    final b = _db.batch()
      ..update(_db.doc('nutzer/$uid'), {'name': neu})
      ..set(_db.doc('namen/$neu'), {'uid': uid});
    if (alterName.isNotEmpty) b.delete(_db.doc('namen/$alterName'));
    await b.commit();
    return neu;
  }

  /// Ändert die Angaben eines öffentlichen Fangs.
  Future<void> fangAendern(String fangId, Map<String, Object?> felder) =>
      _db.doc('faenge/$fangId').update(felder);

  /// Löscht Konto und alle Daten (nur mit Cloud Function).
  Future<void> loeschen(String uid) => _rufen({'aktion': 'loeschen', 'uid': uid});
}

final kontoAdmin = KontoAdmin.instanz;
