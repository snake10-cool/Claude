import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/fische.dart';
import '../models/fang.dart';
import 'fang_dienst.dart';

/// Ein Verein, den ein Nutzer in der App angelegt hat (ab 1.5).
/// Firestore: `vereine/{id}`, Mitglieder in `vereine/{id}/mitglieder/{uid}`,
/// Beitritts-Code in `vereinscodes/{code}` (nur mit bekanntem Code lesbar).
class VereinsKonto {
  VereinsKonto(this.id, Map<String, dynamic> d)
      : name = d['name'] as String? ?? '',
        ort = d['ort'] as String? ?? '',
        regeln = d['regeln'] as String? ?? '',
        admin = d['admin'] as String? ?? '',
        adminName = d['adminName'] as String? ?? '',
        fanglisteOeffentlich = d['fanglisteOeffentlich'] as bool? ?? false;

  final String id;
  final String name;
  final String ort;

  /// Vereins-Regeln und Hinweise (Freitext, pflegt der Admin).
  final String regeln;

  /// uid des Erstellers = Vereins-Admin.
  final String admin;
  final String adminName;

  /// Wer die Vereins-Fangliste (Fangstatistik) sehen darf – entscheidet der
  /// Vereins-Admin: false = nur Mitglieder (Standard), true = öffentlich.
  final bool fanglisteOeffentlich;
}

class VereinsMitglied {
  VereinsMitglied(this.uid, Map<String, dynamic> d)
      : name = d['name'] as String? ?? '',
        seit = (d['seit'] as Timestamp?)?.toDate();

  final String uid;
  final String name;
  final DateTime? seit;
}

/// Fangstatistik eines Vereins aus den öffentlichen Fängen der Mitglieder.
class VereinsStatistik {
  const VereinsStatistik({
    required this.faenge,
    required this.arten,
    required this.groessteJeArt,
    required this.anglerFaenge,
  });

  final int faenge;

  /// Fisch-ID → Anzahl, häufigste zuerst.
  final List<MapEntry<String, int>> arten;

  /// Fisch-ID → größter Fang (cm) mit Name des Anglers.
  final Map<String, ({double cm, String name})> groessteJeArt;

  /// Name → Anzahl Fänge, fleißigste zuerst.
  final List<MapEntry<String, int>> anglerFaenge;
}

/// Rechnet die Statistik aus. [namen]: uid → Anzeigename. Nur Fänge seit
/// [ab] zählen (z. B. dieses Jahr).
VereinsStatistik vereinsStatistik(List<Fang> faenge, Map<String, String> namen,
    {DateTime? ab}) {
  final arten = <String, int>{};
  final angler = <String, int>{};
  final groesste = <String, ({double cm, String name})>{};
  var anzahl = 0;
  for (final f in faenge) {
    if (ab != null && f.datum.isBefore(ab)) continue;
    anzahl++;
    arten[f.fischId] = (arten[f.fischId] ?? 0) + 1;
    final name = namen[f.uid] ?? f.nutzerName;
    angler[name] = (angler[name] ?? 0) + 1;
    final cm = f.laengeCm;
    if (cm != null && cm > (groesste[f.fischId]?.cm ?? 0)) {
      groesste[f.fischId] = (cm: cm, name: name);
    }
  }
  int absteigend(MapEntry<String, int> a, MapEntry<String, int> b) =>
      b.value != a.value ? b.value.compareTo(a.value) : a.key.compareTo(b.key);
  return VereinsStatistik(
    faenge: anzahl,
    arten: arten.entries.toList()..sort(absteigend),
    groessteJeArt: groesste,
    anglerFaenge: angler.entries.toList()..sort(absteigend),
  );
}

/// Kurzer Name einer Art für die Statistik.
String artName(String fischId) =>
    (fischById(fischId)?.name ?? fischId).split(' (').first;

class VereinsDienst {
  VereinsDienst._();

  static final instanz = VereinsDienst._();

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _vereine =>
      _db.collection('vereine');
  CollectionReference<Map<String, dynamic>> _mitglieder(String id) =>
      _db.collection('vereine/$id/mitglieder');
  CollectionReference<Map<String, dynamic>> _meine(String uid) =>
      _db.collection('nutzer/$uid/vereine');
  CollectionReference<Map<String, dynamic>> get _codes =>
      _db.collection('vereinscodes');

  static const _zeichen = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

  static String neuerCode([Random? zufall]) {
    final r = zufall ?? Random.secure();
    return List.generate(6, (_) => _zeichen[r.nextInt(_zeichen.length)])
        .join();
  }

  /// IDs und Namen meiner Vereine.
  Stream<Map<String, String>> meine(String uid) =>
      _meine(uid).snapshots().map((s) => {
            for (final d in s.docs) d.id: d.data()['name'] as String? ?? '',
          });

  Stream<VereinsKonto?> verein(String id) => _vereine
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? VereinsKonto(d.id, d.data()!) : null);

  Stream<List<VereinsMitglied>> mitglieder(String id) => _mitglieder(id)
      .limit(500)
      .snapshots()
      .map((s) => s.docs.map((d) => VereinsMitglied(d.id, d.data())).toList()
        ..sort((a, b) => a.name.compareTo(b.name)));

  /// Beitritts-Code (nur für den Vereins-Admin lesbar).
  Future<String?> code(String vereinId, String adminUid) async {
    final s = await _codes
        .where('admin', isEqualTo: adminUid)
        .where('vereinId', isEqualTo: vereinId)
        .limit(1)
        .get();
    return s.docs.isEmpty ? null : s.docs.first.id;
  }

  /// Legt einen Verein an. Der Ersteller ist Admin und erstes Mitglied.
  Future<String> anlegen({
    required String uid,
    required String nutzerName,
    required String name,
    required String ort,
  }) async {
    final doc = _vereine.doc();
    final code = neuerCode();
    final batch = _db.batch()
      ..set(doc, {
        'name': name,
        'ort': ort,
        'regeln': '',
        'admin': uid,
        'adminName': nutzerName,
        'erstellt': FieldValue.serverTimestamp(),
      })
      ..set(_codes.doc(code), {'vereinId': doc.id, 'admin': uid})
      ..set(_mitglieder(doc.id).doc(uid), {
        'name': nutzerName,
        'seit': FieldValue.serverTimestamp(),
        'code': code,
      })
      ..set(_meine(uid).doc(doc.id), {'name': name});
    await batch.commit();
    return doc.id;
  }

  /// Mit Code beitreten. Gibt die Vereins-ID zurück.
  Future<String> beitreten(String uid, String nutzerName, String eingabe) async {
    final code = eingabe.trim().toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{6}$').hasMatch(code)) {
      throw Exception('Der Code hat 6 Zeichen.');
    }
    final c = await _codes.doc(code).get();
    final vereinId = c.data()?['vereinId'] as String?;
    if (vereinId == null) throw Exception('Kein Verein mit diesem Code.');
    final v = await _vereine.doc(vereinId).get();
    if (!v.exists) throw Exception('Kein Verein mit diesem Code.');
    final batch = _db.batch()
      ..set(_mitglieder(vereinId).doc(uid), {
        'name': nutzerName,
        'seit': FieldValue.serverTimestamp(),
        'code': code,
      })
      ..set(_meine(uid).doc(vereinId), {'name': v.data()?['name'] ?? ''});
    await batch.commit();
    final admin = v.data()?['admin'] as String?;
    if (admin != null && admin != uid) {
      await fangDienst.nachricht(
          admin, uid, nutzerName, 'verein', 'ist deinem Verein beigetreten');
    }
    return vereinId;
  }

  Future<void> regelnSetzen(String id, String regeln) =>
      _vereine.doc(id).update({'regeln': regeln.trim()});

  Future<void> bearbeiten(String id, {required String name, required String ort}) =>
      _vereine.doc(id).update({'name': name.trim(), 'ort': ort.trim()});

  /// Vereins-Admin: Fangliste öffentlich oder nur für Mitglieder.
  Future<void> fanglisteSichtbarkeitSetzen(String id, bool oeffentlich) =>
      _vereine.doc(id).update({'fanglisteOeffentlich': oeffentlich});

  /// Legt die Fangliste des Jahres als Zusammenfassung ab
  /// (`vereine/{id}/fangliste/{jahr}`). Wer sie lesen darf, regeln die
  /// Firestore-Regeln nach [VereinsKonto.fanglisteOeffentlich].
  Future<void> fanglisteVeroeffentlichen(
          String id, int jahr, VereinsStatistik st) =>
      _db.doc('vereine/$id/fangliste/$jahr').set({
        'faenge': st.faenge,
        'arten': {for (final a in st.arten.take(40)) a.key: a.value},
        'angler': [
          for (final a in st.anglerFaenge.take(5))
            {'name': a.key, 'anzahl': a.value},
        ],
        'stand': FieldValue.serverTimestamp(),
      });

  Future<void> verlassen(String id, String uid) async {
    final batch = _db.batch()
      ..delete(_mitglieder(id).doc(uid))
      ..delete(_meine(uid).doc(id));
    await batch.commit();
  }

  /// Admin entfernt ein Mitglied (dessen eigene Liste räumt die App beim
  /// nächsten Öffnen auf).
  Future<void> entfernen(String id, String uid) =>
      _mitglieder(id).doc(uid).delete();

  /// Admin löst den Verein auf.
  Future<void> aufloesen(String id, String adminUid) async {
    final code = await this.code(id, adminUid);
    final mitglieder = await _mitglieder(id).get();
    final termine = await _db.collection('vereine/$id/termine').get();
    var fangliste = const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    try {
      fangliste = (await _db.collection('vereine/$id/fangliste').get()).docs;
    } catch (_) {}
    final batch = _db.batch();
    for (final m in [...mitglieder.docs, ...termine.docs, ...fangliste]) {
      batch.delete(m.reference);
    }
    if (code != null) batch.delete(_codes.doc(code));
    batch
      ..delete(_meine(adminUid).doc(id))
      ..delete(_vereine.doc(id));
    await batch.commit();
  }

  /// Öffentliche Fänge aller Mitglieder (je Mitglied die letzten [max]).
  Future<List<Fang>> faenge(List<VereinsMitglied> mitglieder,
      {int max = 100}) async {
    final listen = await Future.wait([
      for (final m in mitglieder)
        fangDienst
            .faengeVon(m.uid, max: max)
            .catchError((Object _) => <Fang>[]),
    ]);
    return listen.expand((l) => l).toList();
  }

  /// Beim Konto-Löschen: aus allen Vereinen austreten, eigene auflösen.
  Future<void> allesLoeschen(String uid) async {
    final meine = await _meine(uid).get();
    for (final d in meine.docs) {
      try {
        final v = await _vereine.doc(d.id).get();
        if (v.data()?['admin'] == uid) {
          await aufloesen(d.id, uid);
        } else {
          await verlassen(d.id, uid);
        }
      } catch (_) {
        await d.reference.delete().catchError((_) {});
      }
    }
  }
}

final vereinsDienst = VereinsDienst.instanz;
