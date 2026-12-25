import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../konfig/firebase_konfig.dart';
import '../modelle/modelle.dart';
import 'daten.dart';

/// Verbindet die [Daten] mit Firebase.
///
/// Prinzip: Die App arbeitet weiter mit ihren Daten im Speicher. Was sich
/// ändert, wird nach kurzer Pause in Firestore geschrieben – mit einem
/// Drei-Wege-Abgleich, damit gleichzeitige Änderungen anderer (z. B. zwei
/// Leute treten demselben Schwarm bei) nicht verloren gehen. Änderungen der
/// anderen kommen live über Listener herein.
///
/// Lokal heißt das eigene Profil immer `ich`; online steht dort die
/// Konto-ID (anonyme Anmeldung). Beim Hoch- und Herunterladen wird das
/// umgeschrieben.
class Online {
  Online._(this.d, this.uid);

  final Daten d;
  final String uid;
  final _db = FirebaseFirestore.instance;
  final _abos = <StreamSubscription<Object?>>[];

  /// Letzter bekannter Stand je Dokument (für den Drei-Wege-Abgleich).
  final _basis = <String, Map<String, dynamic>>{};
  Timer? _verzoegerung;
  bool _schreibt = false;
  bool _nochmal = false;

  static Online? aktiv;

  /// Startet Firebase, wenn es eingerichtet ist. Sonst bleibt alles lokal.
  static Future<Online?> starten(Daten d) async {
    if (!FirebaseKonfig.eingerichtet) return null;
    try {
      await Firebase.initializeApp(options: FirebaseKonfig.optionen);
      final auth = FirebaseAuth.instance;
      final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
      if (user == null) return null;
      final o = Online._(d, user.uid);
      aktiv = o;
      await o._erstesLaden();
      o._zuhoeren();
      return o;
    } catch (e) {
      debugPrint('Firebase nicht erreichbar, bleibe lokal: $e');
      return null;
    }
  }

  // ── IDs umschreiben ──────────────────────────────────────────────

  Map<String, dynamic> _hoch(Map<String, dynamic> j) =>
      _ersetzen(j, Daten.ichId, uid);
  Map<String, dynamic> _runter(Map<String, dynamic> j) =>
      _ersetzen(j, uid, Daten.ichId);

  Map<String, dynamic> _ersetzen(
    Map<String, dynamic> j,
    String von,
    String nach,
  ) => (jsonDecode(jsonEncode(j).replaceAll('"$von"', '"$nach"')) as Map)
      .cast<String, dynamic>();

  // ── Laden und Zuhören ────────────────────────────────────────────

  Future<void> _erstesLaden() async {
    final eigenes = await _db.doc('profile/$uid').get();
    if (eigenes.exists) {
      final p = Profil.fromJson(_runter(eigenes.data()!));
      d.profile[Daten.ichId] = p;
      _basis['profile/$uid'] = eigenes.data()!;
    } else {
      _merke('profile/$uid', _hoch(d.ich.toJson()));
      await _db
          .doc('profile/$uid')
          .set(_hoch(d.ich.toJson())..['geraeteId'] = d.geraeteId);
    }
  }

  void _zuhoeren() {
    void sammlung(
      String name,
      void Function(String id, Map<String, dynamic>? j) anwenden, {
      Query<Map<String, dynamic>>? abfrage,
    }) {
      final q = abfrage ?? _db.collection(name);
      _abos.add(
        q.snapshots().listen((s) {
          var geaendert = false;
          for (final c in s.docChanges) {
            final pfad = '$name/${c.doc.id}';
            if (c.type == DocumentChangeType.removed) {
              _basis.remove(pfad);
              anwenden(c.doc.id, null);
            } else {
              final roh = c.doc.data();
              if (roh == null) continue;
              _basis[pfad] = roh;
              anwenden(c.doc.id, _runter(roh));
            }
            geaendert = true;
          }
          if (geaendert) d.vonAussenGeaendert();
        }, onError: (Object e) => debugPrint('Listener $name: $e')),
      );
    }

    sammlung('profile', (id, j) {
      if (id == uid) return; // Das eigene Profil schreibt nur dieses Handy.
      j == null ? d.profile.remove(id) : d.profile[id] = Profil.fromJson(j);
    });
    sammlung(
      'apps',
      (id, j) =>
          j == null ? d.apps.remove(id) : d.apps[id] = AppEintrag.fromJson(j),
    );
    sammlung(
      'gruppen',
      (id, j) =>
          j == null ? d.gruppen.remove(id) : d.gruppen[id] = Gruppe.fromJson(j),
    );
    sammlung('sechzehn', (id, j) {
      d.sechzehn.removeWhere((t) => _sechzehnId(t) == id);
      if (j != null) d.sechzehn.add(Teilnahme.fromJson(j));
    });
    sammlung('wiki', (id, j) {
      d.wiki.removeWhere((w) => w.id == id);
      if (j != null) d.wiki.add(WikiEintrag.fromJson(j));
    });
    sammlung(
      'direkt',
      (id, j) {
        if (j == null) return;
        final lokal =
            id.split('|').map((x) => x == uid ? Daten.ichId : x).toList()
              ..sort();
        d.direkt[lokal.join('|')] = liste(
          j['nachrichten'],
          (n) => Nachricht.fromJson((n as Map).cast<String, dynamic>()),
        );
      },
      abfrage: _db.collection('direkt').where('teilnehmer', arrayContains: uid),
    );
    // Gutschriften: Punkte, die andere mir geben (bestätigtes Feedback usw.).
    _abos.add(
      _db
          .collection('gutschriften')
          .where('an', isEqualTo: uid)
          .snapshots()
          .listen((s) async {
            for (final c in s.docChanges.where(
              (c) => c.type == DocumentChangeType.added,
            )) {
              final g = c.doc.data();
              if (g == null) continue;
              d.buchen(
                d.ich,
                (g['betrag'] as num).toInt(),
                '${g['grund']}',
                tag: d.heute,
              );
              await c.doc.reference.delete();
            }
            d.speichern();
          }),
    );
  }

  String _sechzehnId(Teilnahme t) =>
      '${t.profilId == Daten.ichId ? uid : t.profilId}_${t.appId}_${t.startTag}';

  // ── Schreiben ────────────────────────────────────────────────────

  /// Wird nach jedem `speichern()` aufgerufen; schreibt gebündelt.
  void geaendert() {
    _verzoegerung?.cancel();
    _verzoegerung = Timer(const Duration(milliseconds: 1200), _hochladen);
  }

  /// Punkte für jemand anderen: wird dort beim nächsten Öffnen gutgeschrieben.
  Future<void> gutschrift(String profilId, int betrag, String grund) async {
    if (profilId == Daten.ichId || betrag <= 0) return;
    await _db.collection('gutschriften').add({
      'an': profilId,
      'von': uid,
      'betrag': betrag,
      'grund': grund,
      'zeit': FieldValue.serverTimestamp(),
    });
  }

  void _merke(String pfad, Map<String, dynamic> j) => _basis[pfad] = j;

  Future<void> _hochladen() async {
    if (_schreibt) {
      _nochmal = true;
      return;
    }
    _schreibt = true;
    try {
      final docs = <String, Map<String, dynamic>>{
        'profile/$uid': _hoch(d.ich.toJson())..['geraeteId'] = d.geraeteId,
        for (final a in d.apps.values) 'apps/${a.id}': _hoch(a.toJson()),
        for (final g in d.gruppen.values) 'gruppen/${g.id}': _hoch(g.toJson()),
        for (final t in d.sechzehn.where((t) => t.profilId == Daten.ichId))
          'sechzehn/${_sechzehnId(t)}': _hoch(t.toJson()),
        for (final w in d.wiki.where((w) => w.vonId == Daten.ichId))
          'wiki/${w.id}': _hoch(w.toJson()),
        for (final e in d.direkt.entries)
          'direkt/${(e.key.split('|').map((x) => x == Daten.ichId ? uid : x).toList()..sort()).join('|')}':
              {
                'teilnehmer': e.key
                    .split('|')
                    .map((x) => x == Daten.ichId ? uid : x)
                    .toList(),
                'nachrichten': [for (final n in e.value) _hoch(n.toJson())],
              },
      };
      for (final e in docs.entries) {
        final basis = _basis[e.key];
        if (basis != null && _gleich(basis, e.value)) continue;
        await _db.runTransaction((tx) async {
          final ref = _db.doc(e.key);
          final remote = (await tx.get(ref)).data();
          final neu = remote == null || basis == null
              ? e.value
              : dreiWege(basis, e.value, remote);
          tx.set(ref, neu);
          _basis[e.key] = neu;
        });
      }
    } catch (e) {
      debugPrint('Hochladen fehlgeschlagen: $e');
    } finally {
      _schreibt = false;
      if (_nochmal) {
        _nochmal = false;
        geaendert();
      }
    }
  }

  bool _gleich(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

  /// Konto löschen: Profil, eigene Apps und Tests weg, Anmeldung löschen.
  Future<void> kontoLoeschen() async {
    final b = _db.batch();
    b.delete(_db.doc('profile/$uid'));
    for (final a in d.apps.values.where((a) => a.besitzerId == Daten.ichId)) {
      b.delete(_db.doc('apps/${a.id}'));
    }
    for (final t in d.sechzehn.where((t) => t.profilId == Daten.ichId)) {
      b.delete(_db.doc('sechzehn/${_sechzehnId(t)}'));
    }
    await b.commit();
    for (final a in _abos) {
      await a.cancel();
    }
    await FirebaseAuth.instance.currentUser?.delete();
    aktiv = null;
  }
}

/// Drei-Wege-Abgleich zweier JSON-Stände gegen ihre gemeinsame [basis].
///
/// Pro Feld: Hat nur eine Seite etwas geändert, gewinnt sie. Haben beide
/// geändert, werden Listen zusammengeführt (Einträge mit `id`/`profilId`
/// einzeln, einfache Listen als Menge); sonst gewinnt die lokale Seite.
Map<String, dynamic> dreiWege(
  Map<String, dynamic> basis,
  Map<String, dynamic> lokal,
  Map<String, dynamic> remote,
) {
  final ergebnis = <String, dynamic>{};
  for (final k in {...basis.keys, ...lokal.keys, ...remote.keys}) {
    final b = basis[k], l = lokal[k], r = remote[k];
    final lGleich = jsonEncode(l) == jsonEncode(b);
    final rGleich = jsonEncode(r) == jsonEncode(b);
    Object? wert;
    if (lGleich) {
      wert = r;
    } else if (rGleich) {
      wert = l;
    } else if (l is Map && r is Map) {
      wert = dreiWege(
        (b is Map ? b : const {}).cast<String, dynamic>(),
        l.cast<String, dynamic>(),
        r.cast<String, dynamic>(),
      );
    } else if (l is List && r is List) {
      wert = _listen(b is List ? b : const [], l, r);
    } else {
      wert = l;
    }
    if (wert != null || lokal.containsKey(k) || remote.containsKey(k)) {
      ergebnis[k] = wert;
    }
  }
  return ergebnis;
}

Object? _schluessel(Object? x) {
  if (x is Map) return x['id'] ?? x['profilId'];
  return null;
}

List<dynamic> _listen(List<dynamic> b, List<dynamic> l, List<dynamic> r) {
  final mitIds = [...b, ...l, ...r].every((x) => _schluessel(x) != null);
  if (mitIds) {
    Map<Object?, dynamic> idx(List<dynamic> x) => {
      for (final e in x) _schluessel(e): e,
    };
    final bi = idx(b), li = idx(l), ri = idx(r);
    final aus = <dynamic>[];
    for (final id in {...ri.keys, ...li.keys}) {
      final inB = bi.containsKey(id),
          inL = li.containsKey(id),
          inR = ri.containsKey(id);
      if (inB && (!inL || !inR)) continue; // auf einer Seite gelöscht
      if (inL && inR) {
        final lb = bi[id];
        aus.add(
          lb is Map && li[id] is Map && ri[id] is Map
              ? dreiWege(
                  lb.cast<String, dynamic>(),
                  (li[id] as Map).cast<String, dynamic>(),
                  (ri[id] as Map).cast<String, dynamic>(),
                )
              : li[id],
        );
      } else {
        aus.add(inL ? li[id] : ri[id]);
      }
    }
    return aus;
  }
  // Einfache Liste wie eine Menge behandeln.
  final bs = b.map(jsonEncode).toSet(),
      ls = l.map(jsonEncode).toSet(),
      rs = r.map(jsonEncode).toSet();
  final dazu = ls.difference(bs), weg = bs.difference(ls);
  return rs.union(dazu).difference(weg).map(jsonDecode).toList();
}
