import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'gewaesser_tipps.dart';
import 'package:latlong2/latlong.dart';

import '../models/fang.dart';
import 'wettfischen.dart';
import 'vereine.dart';
import 'punkte.dart';
import 'seltenheit.dart';
import '../i18n/sprache.dart';

/// Ein Wunsch oder eine Meldung.
class Eintrag {
  Eintrag(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        // Neuigkeiten speichern den Absender unter „von“.
        uid = doc.data()?['uid'] as String? ??
            doc.data()?['von'] as String? ??
            '',
        nutzerName = doc.data()?['nutzerName'] as String? ?? '',
        text = doc.data()?['text'] as String? ?? '',
        typ = doc.data()?['typ'] as String? ?? '',
        bezug = doc.data()?['bezug'] as String? ?? '',
        status = doc.data()?['status'] as String? ?? 'neu',
        antwort = doc.data()?['antwort'] as String?,
        erstellt =
            (doc.data()?['erstellt'] as Timestamp?)?.toDate() ?? DateTime.now();

  final String id;
  final String uid;
  final String nutzerName;
  final String text;
  final String typ;
  final String bezug;
  final String status;
  final String? antwort;
  final DateTime erstellt;
}

class PreisVorschlag {
  PreisVorschlag(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        nutzerName = doc.data()?['nutzerName'] as String? ?? '',
        gewaesserId = doc.data()?['gewaesserId'] as String? ?? '',
        gewaesserName = doc.data()?['gewaesserName'] as String? ?? '',
        art = doc.data()?['art'] as String? ?? '',
        euro = (doc.data()?['euro'] as num?)?.toDouble() ?? 0,
        notiz = doc.data()?['notiz'] as String? ?? '';

  final String id;
  final String nutzerName;
  final String gewaesserId;
  final String gewaesserName;
  final String art;
  final double euro;
  final String notiz;
}

/// Von Anglern eingereichte Infos zu einem Gewässer (wartet auf Prüfung).
class InfoVorschlag {
  InfoVorschlag(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        nutzerName = doc.data()?['nutzerName'] as String? ?? '',
        gewaesserId = doc.data()?['gewaesserId'] as String? ?? '',
        gewaesserName = doc.data()?['gewaesserName'] as String? ?? '',
        fische = [
          for (final f in (doc.data()?['fische'] as List?) ?? const [])
            f as String,
        ],
        verkauf = doc.data()?['verkauf'] as String? ?? '',
        url = doc.data()?['url'] as String? ?? '',
        text = doc.data()?['text'] as String? ?? '';

  final String id;
  final String nutzerName;
  final String gewaesserId;
  final String gewaesserName;
  final List<String> fische;
  final String verkauf;
  final String url;
  final String text;
}

/// Geprüfte Community-Infos zu einem Gewässer.
class GepruefteInfos {
  GepruefteInfos(Map<String, dynamic>? d)
      : fische = [
          for (final f in (d?['fische'] as List?) ?? const []) f as String,
        ],
        eintraege = [
          for (final e in (d?['eintraege'] as List?) ?? const [])
            e as Map<String, dynamic>,
        ];

  final List<String> fische;

  /// {verkauf, url, text, von, datum}
  final List<Map<String, dynamic>> eintraege;

  bool get leer => fische.isEmpty && eintraege.isEmpty;
}

class Ausruestung {
  const Ausruestung({
    this.id = '',
    required this.name,
    this.art = 'Rute',
    this.notiz = '',
  });

  factory Ausruestung.ausDoc(DocumentSnapshot<Map<String, dynamic>> d) =>
      Ausruestung(
        id: d.id,
        name: d.data()?['name'] as String? ?? '',
        art: d.data()?['art'] as String? ?? 'Rute',
        notiz: d.data()?['notiz'] as String? ?? '',
      );

  final String id;
  final String name;
  final String art;
  final String notiz;
}

class Messung {
  Messung(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        uid = doc.data()?['uid'] as String? ?? '',
        nutzerName = doc.data()?['nutzerName'] as String? ?? '',
        grad = (doc.data()?['grad'] as num?)?.toDouble() ?? 0,
        zeit = (doc.data()?['zeit'] as Timestamp?)?.toDate() ?? DateTime.now();

  final String id;
  final String uid;
  final String nutzerName;
  final double grad;
  final DateTime zeit;
}

class RangEintrag {
  RangEintrag(this.uid, Map roh)
      : name = roh['name'] as String? ?? '',
        verein = roh['verein'] as String? ?? '',
        faenge = (roh['faenge'] as num?)?.toInt() ?? 0,
        arten = (roh['arten'] as num?)?.toInt() ?? 0,
        groesster = (roh['groesster'] as num?)?.toDouble() ?? 0,
        petri = (roh['petri'] as num?)?.toInt() ?? 0,
        punkte = (roh['punkte'] as num?)?.toInt() ?? 0,
        groesste = {
          for (final e in ((roh['groesste'] as Map?) ?? const {}).entries)
            if (e.value is num) e.key as String: (e.value as num).toDouble(),
        },
        challengeLaenge =
            ((roh['challenge'] as Map?)?['laenge'] as num?)?.toDouble(),
        challengeFisch = (roh['challenge'] as Map?)?['fisch'] as String?,
        challengeGewaesser =
            (roh['challenge'] as Map?)?['gewaesser'] as String? ?? '',
        challengeDatum = ((roh['challenge'] as Map?)?['datum'] as num?) == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(
                ((roh['challenge'] as Map)['datum'] as num).toInt());

  final String uid;
  final String name;
  final String verein;
  final int faenge;
  final int arten;
  final double groesster;
  final int petri;

  /// Punkte (im Hintergrund berechnet, siehe `punkte.dart`).
  final int punkte;

  /// Größter gültiger Fang pro Fischart in cm.
  final Map<String, double> groesste;
  final double? challengeLaenge;
  final String? challengeFisch;
  final String challengeGewaesser;
  final DateTime? challengeDatum;
}

class CommunityPreis {
  CommunityPreis(this.roh)
      : art = roh['art'] as String? ?? '',
        euro = (roh['euro'] as num?)?.toDouble() ?? 0,
        von = roh['von'] as String? ?? '',
        datum = DateTime.fromMillisecondsSinceEpoch(
            (roh['datum'] as num?)?.toInt() ?? 0);

  final Map<String, dynamic> roh;
  final String art;
  final double euro;
  final String von;
  final DateTime datum;
}

class Treffen {
  Treffen(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        uid = doc.data()?['uid'] as String? ?? '',
        nutzerName = doc.data()?['nutzerName'] as String? ?? '',
        gewaesser = doc.data()?['gewaesser'] as String? ?? '',
        text = doc.data()?['text'] as String? ?? '',
        zeit = (doc.data()?['zeit'] as Timestamp?)?.toDate() ?? DateTime.now(),
        zusagen = (doc.data()?['zusagen'] as Map?)?.map(
                (k, v) => MapEntry(k as String, v as String)) ??
            const {},
        fahrten = (doc.data()?['fahrten'] as Map?)?.map(
                (k, v) => MapEntry(k as String, Fahrt(v as Map))) ??
            const {};

  final String id;
  final String uid;
  final String nutzerName;
  final String gewaesser;
  final String text;
  final DateTime zeit;

  /// uid → @Name.
  final Map<String, String> zusagen;

  /// uid → Mitfahr-Angebot oder -Wunsch.
  final Map<String, Fahrt> fahrten;
}

/// "Ich fahre ab Braunau, 2 Plätze frei" oder "Suche Mitfahrt ab Ried".
class Fahrt {
  Fahrt(Map roh)
      : name = roh['name'] as String? ?? '',
        biete = roh['biete'] as bool? ?? true,
        plaetze = (roh['plaetze'] as num?)?.toInt() ?? 0,
        von = roh['von'] as String? ?? '';

  final String name;
  final bool biete;
  final int plaetze;
  final String von;
}

class Bewertung {
  Bewertung(DocumentSnapshot<Map<String, dynamic>> doc)
      : uid = doc.id,
        nutzerName = doc.data()?['nutzerName'] as String? ?? '',
        sterne = (doc.data()?['sterne'] as num?)?.toInt() ?? 0,
        tipp = doc.data()?['tipp'] as String? ?? '',
        erstellt =
            (doc.data()?['erstellt'] as Timestamp?)?.toDate() ?? DateTime.now();

  final String uid;
  final String nutzerName;
  final int sterne;
  final String tipp;
  final DateTime erstellt;
}

class Koeder {
  Koeder({
    this.id = '',
    required this.name,
    this.art = '',
    this.notiz = '',
    this.foto,
  });

  Koeder.ausDoc(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        name = doc.data()?['name'] as String? ?? '',
        art = doc.data()?['art'] as String? ?? '',
        notiz = doc.data()?['notiz'] as String? ?? '',
        foto = doc.data()?['foto'] as String?;

  final String id;
  final String name;
  final String art;
  final String notiz;

  /// Kleines Foto als Base64.
  final String? foto;

  Map<String, dynamic> daten() =>
      {'name': name, 'art': art, 'notiz': notiz, 'foto': foto};
}

class Ausflug {
  Ausflug({
    this.id = '',
    required this.gewaesser,
    required this.start,
    required this.ende,
    this.notiz = '',
  });

  Ausflug.ausDoc(DocumentSnapshot<Map<String, dynamic>> doc)
      : id = doc.id,
        gewaesser = doc.data()?['gewaesser'] as String? ?? '',
        start = (doc.data()?['start'] as Timestamp?)?.toDate() ?? DateTime.now(),
        ende = (doc.data()?['ende'] as Timestamp?)?.toDate() ?? DateTime.now(),
        notiz = doc.data()?['notiz'] as String? ?? '';

  final String id;
  final String gewaesser;
  final DateTime start;
  final DateTime ende;
  final String notiz;

  Duration get dauer => ende.difference(start);

  Map<String, dynamic> daten() => {
        'gewaesser': gewaesser,
        'start': Timestamp.fromDate(start),
        'ende': Timestamp.fromDate(ende),
        'notiz': notiz,
      };
}

/// Wird erst benutzt, wenn Firebase eingerichtet ist (Dart-Globals sind lazy).
final fangDienst = FangDienst();

/// Fänge in Firestore.
///
/// Öffentliche Fänge liegen in `faenge`, private in `nutzer/{uid}/privat`.
/// So kommt der Feed ohne zusammengesetzten Index aus. Fotos liegen
/// verkleinert als Base64 in `fotos/{fangId}` (funktioniert im Gratis-Tarif).
class FangDienst {
  final _db = FirebaseFirestore.instance;

  /// Ohne Netz bestätigt Firestore Schreibvorgänge erst, wenn wieder Empfang
  /// da ist. Die Änderung ist aber schon lokal gespeichert und wird später
  /// automatisch hochgeladen – deshalb nicht ewig warten.
  ///
  /// `then((_) {})` macht daraus immer ein `Future<void>`: Bei `add()` kommt
  /// sonst ein `Future<DocumentReference>` an, und `onTimeout: () {}` passt
  /// nicht zu dessen Typ – der Eintrag wird gespeichert, aber es kommt
  /// trotzdem ein Fehler (und beim zweiten Versuch ein Duplikat).
  static Future<void> _offline(Future<Object?> schreiben) =>
      schreiben.then((_) {}).timeout(
            const Duration(seconds: 4),
            onTimeout: () {},
          );
  final _fotoCache = <String, Uint8List?>{};

  CollectionReference<Map<String, dynamic>> get _oeff =>
      _db.collection('faenge');
  CollectionReference<Map<String, dynamic>> _privat(String uid) =>
      _db.collection('nutzer/$uid/privat');
  CollectionReference<Map<String, dynamic>> get _fotos =>
      _db.collection('fotos');

  /// Alle eigenen Fänge (öffentlich und privat), neueste zuerst.
  Stream<List<Fang>> meineFaenge(String uid) {
    late StreamController<List<Fang>> controller;
    var oeffentlich = <Fang>[];
    var privat = <Fang>[];
    var oeffDa = false, privatDa = false;
    final abos = <StreamSubscription<dynamic>>[];

    // Erst senden, wenn beide Teile einmal da sind – sonst sieht man
    // kurz nur die Hälfte (Statistik, PDF, Rangliste).
    void senden() {
      if (!oeffDa || !privatDa) return;
      controller.add([...oeffentlich, ...privat]
        ..sort((a, b) => b.datum.compareTo(a.datum)));
    }

    controller = StreamController<List<Fang>>(
      onListen: () {
        abos
          ..add(_oeff.where('uid', isEqualTo: uid).snapshots().listen((s) {
            oeffentlich = s.docs
                .map((d) => Fang.fromFirestore(d, oeffentlich: true))
                .toList();
            oeffDa = true;
            senden();
          }, onError: controller.addError))
          ..add(_privat(uid).snapshots().listen((s) {
            privat = s.docs
                .map((d) => Fang.fromFirestore(d, oeffentlich: false))
                .toList();
            privatDa = true;
            senden();
          }, onError: controller.addError));
      },
      onCancel: () async {
        for (final a in abos) {
          await a.cancel();
        }
      },
    );
    return controller.stream;
  }

  /// Die neuesten öffentlichen Fänge aller Nutzer.
  Stream<List<Fang>> feed({int anzahl = 50}) => _oeff
      .orderBy('erstellt', descending: true)
      .limit(anzahl)
      .snapshots()
      .map((s) => s.docs
          .map((d) => Fang.fromFirestore(d, oeffentlich: true))
          .toList());

  /// Öffentliche Fänge an einem Gewässer (Gewässerseite).
  Stream<List<Fang>> faengeAmGewaesser(String name, {int anzahl = 20}) => _oeff
      .where('gewaesser', isEqualTo: name)
      .limit(anzahl)
      .snapshots()
      .map((s) => s.docs
          .map((d) => Fang.fromFirestore(d, oeffentlich: true))
          .toList()
        ..sort((a, b) => b.datum.compareTo(a.datum)));

  /// Die längsten öffentlichen Fänge (für Rekorde pro Fischart).
  /// Wird 15 Minuten zwischengespeichert, um Lesezugriffe zu sparen.
  Future<List<Fang>> laengsteFaenge({int anzahl = 150, bool neu = false}) {
    final jetzt = DateTime.now();
    if (!neu &&
        _rekordeCache != null &&
        jetzt.difference(_rekordeZeit) < const Duration(minutes: 15)) {
      return _rekordeCache!;
    }
    _rekordeZeit = jetzt;
    return _rekordeCache = _oeff
        .orderBy('laengeCm', descending: true)
        .limit(anzahl)
        .get()
        .then((s) => s.docs
            .map((d) => Fang.fromFirestore(d, oeffentlich: true))
            .toList())
      ..catchError((Object _) {
        _rekordeCache = null;
        return <Fang>[];
      });
  }

  Future<List<Fang>>? _rekordeCache;
  DateTime _rekordeZeit = DateTime(2000);

  /// Speichert einen neuen oder geänderten Fang.
  ///
  /// [vorher] ist der alte Stand beim Bearbeiten (für den Wechsel
  /// öffentlich ↔ privat).
  /// Gibt die ID des Fangs zurück.
  /// Neue Fang-ID, bevor gespeichert wird (verhindert Doppel-Anlagen,
  /// wenn nach einem Fehler nochmal auf Speichern getippt wird).
  String neueFangId() => _oeff.doc().id;

  Future<String> speichern(
    Fang fang, {
    Fang? vorher,
    Uint8List? foto,
    bool fotoEntfernen = false,
    Uint8List? video,
    bool videoEntfernen = false,
    String? neueId,
  }) async {
    final ziel = fang.oeffentlich ? _oeff : _privat(fang.uid);
    final hatFoto = foto != null || (!fotoEntfernen && (vorher?.hatFoto ?? false));
    final id = vorher?.id ?? neueId ?? ziel.doc().id;
    final hatVideo =
        video != null || (!videoEntfernen && (vorher?.hatVideo ?? false));
    final daten =
        fang.kopie(id: id, hatFoto: hatFoto, hatVideo: hatVideo).toFirestore();

    if (vorher != null && vorher.oeffentlich == fang.oeffentlich) {
      await _offline(ziel.doc(id).update(daten));
    } else {
      if (vorher != null) {
        final alt = vorher.oeffentlich ? _oeff : _privat(vorher.uid);
        await _offline(alt.doc(id).delete());
      }
      await _offline(ziel.doc(id).set({
        ...daten,
        'petriHeil': <String>[],
        'erstellt': FieldValue.serverTimestamp(),
      }));
    }

    if (foto != null) {
      await _offline(_fotos.doc(id).set({
        'uid': fang.uid,
        'oeffentlich': fang.oeffentlich,
        'daten': base64Encode(foto),
      }));
      _fotoCache[id] = foto;
    } else if (fotoEntfernen) {
      await _offline(_fotos.doc(id).delete());
      _fotoCache.remove(id);
    } else if (hatFoto && vorher?.oeffentlich != fang.oeffentlich) {
      await _offline(_fotos.doc(id).update({'oeffentlich': fang.oeffentlich}));
    }
    if (video != null) {
      await videoSpeichern(id, fang.uid, fang.oeffentlich, video);
    } else if (videoEntfernen && (vorher?.hatVideo ?? false)) {
      await videoLoeschen(id);
    } else if (hatVideo && vorher?.oeffentlich != fang.oeffentlich) {
      await videoSichtbarkeit(id, fang.oeffentlich);
    }
    return id;
  }

  // ── Fangorte (immer privat) ──

  CollectionReference<Map<String, dynamic>> _fangorte(String uid) =>
      _db.collection('nutzer/$uid/fangorte');

  Future<void> fangortSpeichern(String uid, String fangId, LatLng? ort) =>
      _offline(ort == null
          ? _fangorte(uid).doc(fangId).delete()
          : _fangorte(uid).doc(fangId).set({
              'lat': ort.latitude,
              'lng': ort.longitude,
            }));

  /// Fang-ID → Ort, nur für den Besitzer lesbar.
  Stream<Map<String, LatLng>> fangorte(String uid) =>
      _fangorte(uid).snapshots().map((s) => {
            for (final d in s.docs)
              d.id: LatLng((d.data()['lat'] as num).toDouble(),
                  (d.data()['lng'] as num).toDouble()),
          });

  Future<void> loeschen(Fang fang) async {
    final ort = fang.oeffentlich ? _oeff : _privat(fang.uid);
    // Anhänge zuerst – fehlt eines, darf das Löschen nicht abbrechen.
    await _offline(_fangorte(fang.uid).doc(fang.id).delete())
        .catchError((_) {});
    if (fang.hatFoto) {
      await _offline(_fotos.doc(fang.id).delete()).catchError((_) {});
    }
    if (fang.hatVideo) await videoLoeschen(fang.id).catchError((_) {});
    _fotoCache.remove(fang.id);
    await _offline(ort.doc(fang.id).delete());
  }

  Future<void> petriHeil(Fang fang, String uid,
      {required bool an, String name = ''}) async {
    await _oeff.doc(fang.id).update({
      'petriHeil':
          an ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
    });
    if (an) await _aktivitaet(fang, uid, name, 'petri', '');
  }

  // ── Kommentare ──

  CollectionReference<Map<String, dynamic>> _kommentare(String fangId) =>
      _db.collection('faenge/$fangId/kommentare');

  Stream<List<Eintrag>> kommentare(String fangId) => _kommentare(fangId)
      .orderBy('erstellt')
      .snapshots()
      .map((s) => s.docs.map(Eintrag.new).toList());

  Future<void> kommentieren(Fang fang, String uid, String name, String text) async {
    await _kommentare(fang.id).add({
      'uid': uid,
      'nutzerName': name,
      'text': text,
      'erstellt': FieldValue.serverTimestamp(),
    });
    await _aktivitaet(fang, uid, name, 'kommentar', text);
  }

  Future<void> kommentarLoeschen(String fangId, String id) =>
      _kommentare(fangId).doc(id).delete();

  // ── Aktivitäten (Benachrichtigungen in der App) ──

  CollectionReference<Map<String, dynamic>> _aktivitaeten(String uid) =>
      _db.collection('nutzer/$uid/aktivitaeten');

  Future<void> _aktivitaet(
          Fang fang, String von, String name, String typ, String text) =>
      nachricht(fang.uid, von, name, typ, text, bezug: fang.fischId);

  /// Legt eine Neuigkeit im Postfach von [an] ab (Petri Heil, Kommentar,
  /// Freundschaftsanfrage …). Fehler sind egal – die Aktion selbst zählt.
  Future<void> nachricht(
      String an, String von, String name, String typ, String text,
      {String bezug = ''}) async {
    if (an == von || an.isEmpty) return; // Keine Nachricht an sich selbst.
    try {
      await _offline(_aktivitaeten(an).add({
        'von': von,
        'nutzerName': name,
        'typ': typ,
        'text': text.length > 100 ? '${text.substring(0, 100)}…' : text,
        'bezug': bezug,
        'erstellt': FieldValue.serverTimestamp(),
      }));
    } catch (_) {}
  }

  /// Anzahl Neuigkeiten nach [seit] (für das Glocken-Abzeichen).
  Stream<int> neueAktivitaeten(String uid, DateTime seit) => _aktivitaeten(uid)
      .where('erstellt', isGreaterThan: Timestamp.fromDate(seit))
      .limit(20)
      .snapshots()
      .map((s) => s.docs.length)
      .handleError((_) => 0);

  Stream<List<Eintrag>> aktivitaeten(String uid) => _aktivitaeten(uid)
      .orderBy('erstellt', descending: true)
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(Eintrag.new).toList());

  Future<void> aktivitaetenLeeren(String uid) async {
    for (final d in (await _aktivitaeten(uid).get()).docs) {
      await d.reference.delete();
    }
  }

  // ── Angeltage ──

  CollectionReference<Map<String, dynamic>> get _treffen =>
      _db.collection('treffen');

  Stream<List<Treffen>> kommendeTreffen() => _treffen
      .where('zeit',
          isGreaterThan: Timestamp.fromDate(
              DateTime.now().subtract(const Duration(hours: 6))))
      .orderBy('zeit')
      .limit(50)
      .snapshots()
      .map((s) => s.docs.map(Treffen.new).toList());

  Future<void> treffenAnlegen({
    required String uid,
    required String name,
    required String gewaesser,
    required DateTime zeit,
    required String text,
  }) =>
      _treffen.add({
        'uid': uid,
        'nutzerName': name,
        'gewaesser': gewaesser,
        'zeit': Timestamp.fromDate(zeit),
        'text': text,
        'zusagen': {uid: name},
      });

  Future<void> zusagen(String treffenId, String uid, String name,
          {required bool dabei}) =>
      _treffen.doc(treffenId).update({
        'zusagen.$uid': dabei ? name : FieldValue.delete(),
      });

  Future<void> fahrtSetzen(String treffenId, String uid,
          {required String name,
          required bool biete,
          required int plaetze,
          required String von}) =>
      _offline(_treffen.doc(treffenId).update({
        'fahrten.$uid': {
          'name': name,
          'biete': biete,
          'plaetze': plaetze,
          'von': von,
        },
      }));

  Future<void> fahrtLoeschen(String treffenId, String uid) =>
      _offline(_treffen.doc(treffenId).update({
        'fahrten.$uid': FieldValue.delete(),
      }));

  Future<void> treffenLoeschen(String id) => _treffen.doc(id).delete();

  // ── Premium (z. B. als Gewinn der Monats-Challenge) ──

  Future<DateTime?> premiumBis(String uid) async {
    try {
      final d = await _db.doc('premium/$uid').get();
      return (d.data()?['bis'] as Timestamp?)?.toDate();
    } catch (_) {
      return null;
    }
  }

  /// Nur der Admin darf das (siehe Regeln).
  Future<void> premiumVergeben(String uid, String grund, {int tage = 31}) async {
    final jetzt = DateTime.now();
    final bisher = await premiumBis(uid);
    final start = bisher != null && bisher.isAfter(jetzt) ? bisher : jetzt;
    await _db.doc('premium/$uid').set({
      'bis': Timestamp.fromDate(start.add(Duration(days: tage))),
      'grund': grund,
    });
  }

  /// Premium verschenken (z. B. an Freunde) – über das Konto, nicht über
  /// Google Play. [tage] = null heißt lebenslang. Jederzeit widerrufbar.
  Future<void> premiumSchenken(String uid, {int? tage, String grund = 'Geschenk'}) async {
    if (tage != null) return premiumVergeben(uid, grund, tage: tage);
    await _db.doc('premium/$uid').set({
      'bis': Timestamp.fromDate(DateTime(2200)),
      'grund': grund,
      'lebenslang': true,
    });
  }

  Future<void> premiumWiderrufen(String uid) => _db.doc('premium/$uid').delete();

  Future<Uint8List?> foto(String fangId) async {
    if (_fotoCache.containsKey(fangId)) return _fotoCache[fangId];
    try {
      final doc = await _fotos.doc(fangId).get();
      final daten = doc.data()?['daten'] as String?;
      return _fotoCache[fangId] = daten == null ? null : base64Decode(daten);
    } catch (_) {
      return null;
    }
  }

  // ── Ranglisten: ein Dokument pro Angler und Zeitraum ──
  //
  // rangliste/{zeitraum}/eintraege/{uid} – jeder pflegt nur seinen eigenen
  // Eintrag (beim Öffnen des Fangbuchs). Gelesen werden nur die besten
  // [max] nach dem gewählten Feld, das reicht auch bei vielen Nutzern.
  // Bis alle auf 1.1 sind, kommt noch das alte Sammel-Dokument dazu.

  static String monatsSchluessel(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  CollectionReference<Map<String, dynamic>> _rang(String zeitraum) =>
      _db.collection('rangliste/$zeitraum/eintraege');

  Future<Map<String, RangEintrag>> rangliste(String zeitraum,
      {String feld = 'faenge', int max = 200}) async {
    final ergebnis = await Future.wait([
      _db.doc('rangliste/$zeitraum').get().then<Object?>((d) => d,
          onError: (_) => null),
      _rang(zeitraum).orderBy(feld, descending: true).limit(max).get(),
    ]);
    final alt = ergebnis[0] as DocumentSnapshot<Map<String, dynamic>>?;
    final neu = ergebnis[1] as QuerySnapshot<Map<String, dynamic>>;
    final roh = (alt?.data()?['eintraege'] as Map?) ?? const {};
    return {
      for (final e in roh.entries)
        if (e.value is Map)
          e.key as String: RangEintrag(e.key as String, e.value as Map),
      for (final d in neu.docs) d.id: RangEintrag(d.id, d.data()),
    };
  }

  final _zuletztGeschrieben = <String, String>{};

  /// Berechnet meine Einträge (gesamt, dieser und letzter Monat) aus meinen
  /// öffentlichen Fängen und schreibt sie, wenn sich etwas geändert hat.
  Future<void> _ranglisteKette = Future.value();

  /// Aufrufe laufen nacheinander: Sonst kann ein älterer, langsamer Aufruf
  /// den Eintrag eines neueren mit veraltetem Stand überschreiben.
  Future<void> ranglistePflegen({
    required String uid,
    required String name,
    required String verein,
    required List<Fang> alle,
    required String Function(DateTime monat) challengeFisch,
  }) =>
      _ranglisteKette = _ranglisteKette
          .then((_) => _ranglistePflegenJetzt(
              uid: uid,
              name: name,
              verein: verein,
              alle: alle,
              challengeFisch: challengeFisch))
          .catchError((_) {});

  Future<void> _ranglistePflegenJetzt({
    required String uid,
    required String name,
    required String verein,
    required List<Fang> alle,
    required String Function(DateTime monat) challengeFisch,
  }) async {
    final oeffentlich = alle.where((f) => f.oeffentlich).toList();
    final faktoren = await seltenheit.fuer(oeffentlich);
    final jetzt = DateTime.now();
    final monate = [DateTime(jetzt.year, jetzt.month),
      DateTime(jetzt.year, jetzt.month - 1)];
    final zeitraeume = <String, List<Fang>>{
      'gesamt': oeffentlich,
      for (final m in monate)
        monatsSchluessel(m): oeffentlich
            .where((f) => f.datum.year == m.year && f.datum.month == m.month)
            .toList(),
    };
    for (final e in zeitraeume.entries) {
      final monat = e.key == 'gesamt'
          ? null
          : monate.firstWhere((m) => monatsSchluessel(m) == e.key);
      final eintrag = _rangEintrag(e.value, name, verein,
          monat == null ? null : challengeFisch(monat), faktoren);
      final json = jsonEncode(eintrag);
      final schluessel = '$uid/${e.key}';
      if (_zuletztGeschrieben[schluessel] == json) continue;
      if (!_altEntfernt.contains(schluessel)) {
        // Eintrag aus dem alten Sammel-Dokument (bis 1.0) einmal entfernen.
        _altEntfernt.add(schluessel);
        try {
          await _offline(_db
              .doc('rangliste/${e.key}')
              .update({'eintraege.$uid': FieldValue.delete()}));
        } catch (_) {}
      }
      if (e.value.isEmpty) {
        // Nichts zu melden – einen alten Eintrag gibt es dann nicht mehr.
        await _offline(_rang(e.key).doc(uid).delete());
      } else {
        await _offline(_rang(e.key).doc(uid).set(eintrag));
      }
      _zuletztGeschrieben[schluessel] = json;
    }
  }

  final _altEntfernt = <String>{};

  static Map<String, Object?> _rangEintrag(List<Fang> f, String name,
      String verein, String? challengeFisch, Map<String, double> faktoren) {
    var groesster = 0.0;
    var petri = 0;
    Fang? bester;
    final groesste = groessteProArt(f);
    for (final x in f) {
      if ((groesste[x.fischId] ?? 0) > groesster) groesster = groesste[x.fischId]!;
      petri += x.petriHeil.length;
      if (x.fischId == challengeFisch &&
          fangPruefen(x).zaehlt &&
          x.laengeCm != null &&
          (bester == null || x.laengeCm! > bester.laengeCm!)) {
        bester = x;
      }
    }
    return {
      'name': name,
      'verein': verein,
      'faenge': f.length,
      'arten': f.map((x) => x.fischId).toSet().length,
      'groesster': groesster,
      'petri': petri,
      'punkte': punkteSumme(f, seltenheit: faktoren),
      'groesste': groesste,
      'challenge': bester == null
          ? null
          : {
              'fisch': challengeFisch,
              'laenge': bester.laengeCm,
              'datum': bester.datum.millisecondsSinceEpoch,
              'gewaesser': bester.gewaesser,
            },
    };
  }

  /// Beim Löschen des Kontos: eigene Ranglisten-Einträge entfernen.
  Future<void> _ranglisteEntfernen(String uid) async {
    final jetzt = DateTime.now();
    for (final z in ['gesamt', monatsSchluessel(jetzt),
      monatsSchluessel(DateTime(jetzt.year, jetzt.month - 1))]) {
      try {
        await _db.doc('rangliste/$z').update({'eintraege.$uid': FieldValue.delete()});
      } catch (_) {}
      try {
        await _rang(z).doc(uid).delete();
      } catch (_) {}
    }
  }

  // ── Freunde ──

  CollectionReference<Map<String, dynamic>> _freunde(String uid) =>
      _db.collection('nutzer/$uid/freunde');

  /// Freunde als Map uid → @Name.
  Stream<Map<String, String>> freunde(String uid) =>
      _freunde(uid).snapshots().map((s) => {
            for (final d in s.docs) d.id: d.data()['name'] as String? ?? '',
          });

  /// Fügt einen Freund über seinen @Namen hinzu. Gibt den Namen zurück.
  Future<String> freundHinzufuegen(String meineUid, String handle) async {
    final doc = await _db.doc('namen/$handle').get();
    final uid = doc.data()?['uid'] as String?;
    if (uid == null) throw Exception('@$handle gibt es nicht.');
    if (uid == meineUid) throw Exception('Das bist du selbst 😉');
    await _freunde(meineUid).doc(uid).set({
      'name': handle,
      'seit': FieldValue.serverTimestamp(),
    });
    return handle;
  }

  /// Entfernt die Freundschaft auf beiden Seiten.
  Future<void> freundEntfernen(String meineUid, String freundUid) async {
    await _freunde(meineUid).doc(freundUid).delete();
    try {
      await _freunde(freundUid).doc(meineUid).delete();
    } catch (_) {
      // Ältere einseitige Freundschaft – nichts zu tun.
    }
  }

  // ── Freundschaftsanfragen ──

  CollectionReference<Map<String, dynamic>> _anfragen(String uid) =>
      _db.collection('nutzer/$uid/anfragen');

  /// Offene Anfragen an mich: uid → @Name.
  Stream<Map<String, String>> anfragenAnMich(String uid) =>
      _anfragen(uid).snapshots().map((s) => {
            for (final d in s.docs) d.id: d.data()['name'] as String? ?? '',
          });

  /// Ob ich [andere] schon eine Anfrage geschickt habe.
  Stream<bool> anfrageGesendet(String ich, String andere) => _anfragen(andere)
      .doc(ich)
      .snapshots()
      .map((d) => d.exists)
      .handleError((_) => false);

  Future<void> anfrageSenden(String ich, String meinName, String andere) async {
    await _offline(_anfragen(andere).doc(ich).set({
      'name': meinName,
      'zeit': FieldValue.serverTimestamp(),
    }));
    await nachricht(andere, ich, meinName, 'anfrage', '');
  }

  Future<void> anfrageZurueckziehen(String ich, String andere) =>
      _anfragen(andere).doc(ich).delete();

  /// Nimmt eine Anfrage an: beide werden Freunde.
  Future<void> anfrageAnnehmen(
      String ich, String meinName, String andere, String andererName) async {
    final batch = _db.batch()
      ..set(_freunde(ich).doc(andere),
          {'name': andererName, 'seit': FieldValue.serverTimestamp()})
      ..set(_freunde(andere).doc(ich),
          {'name': meinName, 'seit': FieldValue.serverTimestamp()})
      ..delete(_anfragen(ich).doc(andere));
    await batch.commit();
    await nachricht(andere, ich, meinName, 'freund', '');
  }

  Future<void> anfrageAblehnen(String ich, String andere) =>
      _anfragen(ich).doc(andere).delete();

  /// Anfrage über den @Namen schicken. Gibt den Namen zurück.
  Future<String> anfrageAnHandle(
      String ich, String meinName, String handle) async {
    final doc = await _db.doc('namen/$handle').get();
    final uid = doc.data()?['uid'] as String?;
    if (uid == null) throw Exception('@$handle gibt es nicht.');
    if (uid == ich) throw Exception('Das bist du selbst 😉');
    await anfrageSenden(ich, meinName, uid);
    return handle;
  }

  /// Öffentliches Profil: @Name, Verein, Mitglied seit.
  Future<({String name, String verein, DateTime? seit})> nutzerInfo(
      String uid) async {
    final d = await _db.doc('nutzer/$uid').get();
    return (
      name: d.data()?['name'] as String? ?? '',
      verein: d.data()?['verein'] as String? ?? '',
      seit: (d.data()?['erstellt'] as Timestamp?)?.toDate(),
    );
  }

  /// Öffentliche Fänge eines Nutzers, neueste zuerst.
  Future<List<Fang>> faengeVon(String uid, {int max = 20}) async {
    final s = await _oeff
        .where('uid', isEqualTo: uid)
        .orderBy('datum', descending: true)
        .limit(max)
        .get();
    return s.docs.map((d) => Fang.fromFirestore(d, oeffentlich: true)).toList()
      ..sort((a, b) => b.datum.compareTo(a.datum));
  }

  /// Die neuesten Fänge aller Freunde.
  Future<List<Fang>> freundeFeed(Iterable<String> uids) async {
    final listen = await Future.wait(uids.map(faengeVon));
    return listen.expand((l) => l).toList()
      ..sort((a, b) => b.datum.compareTo(a.datum));
  }

  // ── Preisvorschläge ──

  Future<void> preisVorschlagen({
    required String uid,
    required String nutzerName,
    required String gewaesserId,
    required String gewaesserName,
    required String art,
    required double euro,
    required String notiz,
  }) =>
      _db.collection('preisvorschlaege').add({
        'uid': uid,
        'nutzerName': nutzerName,
        'gewaesserId': gewaesserId,
        'gewaesserName': gewaesserName,
        'art': art,
        'euro': euro,
        'notiz': notiz,
        'erstellt': FieldValue.serverTimestamp(),
      });

  /// Offene Vorschläge (nur für den Administrator).
  Stream<List<PreisVorschlag>> preisVorschlaege() => _db
      .collection('preisvorschlaege')
      .orderBy('erstellt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(PreisVorschlag.new).toList());

  /// Gibt einen Vorschlag frei: der Preis erscheint bei allen in der App.
  Future<void> preisFreigeben(PreisVorschlag v) async {
    final batch = _db.batch()
      ..set(
        _db.doc('gepruefte_preise/${v.gewaesserId}'),
        {
          'preise': FieldValue.arrayUnion([
            {
              'art': v.art,
              'euro': v.euro,
              'von': v.nutzerName,
              'datum': DateTime.now().millisecondsSinceEpoch,
            },
          ]),
        },
        SetOptions(merge: true),
      )
      ..delete(_db.doc('preisvorschlaege/${v.id}'));
    await batch.commit();
  }

  Future<void> preisAblehnen(PreisVorschlag v) =>
      _db.doc('preisvorschlaege/${v.id}').delete();

  /// Geprüfte Community-Preise eines Gewässers.
  Stream<List<CommunityPreis>> gepruefteCommunityPreise(String gewaesserId) => _db
      .doc('gepruefte_preise/$gewaesserId')
      .snapshots()
      .map((d) => [
            for (final p in (d.data()?['preise'] as List?) ?? const [])
              CommunityPreis(p as Map<String, dynamic>),
          ]);

  /// Admin: einen freigegebenen Preis wieder entfernen.
  Future<void> gepruefterPreisEntfernen(String gewaesserId, CommunityPreis p) =>
      _db.doc('gepruefte_preise/$gewaesserId').update({
        'preise': FieldValue.arrayRemove([p.roh]),
      });

  // ── Gewässer-Infos von Anglern ──

  /// "Mehr Infos gewünscht": landet als Wunsch beim Administrator.
  Future<void> infosWuenschen({
    required String uid,
    required String nutzerName,
    required String gewaesserId,
    required String gewaesserName,
  }) =>
      _offline(_wuensche.add({
        'uid': uid,
        'nutzerName': nutzerName,
        'text': trx('@{} wünscht sich mehr Infos zum Gewässer "{}" (Fischarten, Lizenz, Preise).', [nutzerName, gewaesserName]),
        'typ': 'infos',
        'bezug': gewaesserId,
        'status': 'neu',
        'erstellt': FieldValue.serverTimestamp(),
      }));

  Future<void> infosVorschlagen({
    required String uid,
    required String nutzerName,
    required String gewaesserId,
    required String gewaesserName,
    required List<String> fische,
    required String verkauf,
    required String url,
    required String text,
  }) =>
      _offline(_db.collection('gewaesser_infos').add({
        'uid': uid,
        'nutzerName': nutzerName,
        'gewaesserId': gewaesserId,
        'gewaesserName': gewaesserName,
        'fische': fische,
        'verkauf': verkauf,
        'url': url,
        'text': text,
        'erstellt': FieldValue.serverTimestamp(),
      }));

  /// Offene Info-Vorschläge (nur für den Administrator).
  Stream<List<InfoVorschlag>> infoVorschlaege() => _db
      .collection('gewaesser_infos')
      .orderBy('erstellt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(InfoVorschlag.new).toList());

  Future<void> infoFreigeben(InfoVorschlag v) async {
    final eintrag = {
      if (v.verkauf.isNotEmpty) 'verkauf': v.verkauf,
      if (v.url.isNotEmpty) 'url': v.url,
      if (v.text.isNotEmpty) 'text': v.text,
      'von': v.nutzerName,
      'datum': DateTime.now().millisecondsSinceEpoch,
    };
    final batch = _db.batch()
      ..set(
        _db.doc('gepruefte_infos/${v.gewaesserId}'),
        {
          'name': v.gewaesserName,
          if (v.fische.isNotEmpty) 'fische': FieldValue.arrayUnion(v.fische),
          if (eintrag.length > 2) 'eintraege': FieldValue.arrayUnion([eintrag]),
        },
        SetOptions(merge: true),
      )
      ..delete(_db.doc('gewaesser_infos/${v.id}'));
    await batch.commit();
  }

  Future<void> infoAblehnen(InfoVorschlag v) =>
      _db.doc('gewaesser_infos/${v.id}').delete();

  Stream<GepruefteInfos> gepruefteInfos(String gewaesserId) => _db
      .doc('gepruefte_infos/$gewaesserId')
      .snapshots()
      .map((d) => GepruefteInfos(d.data()));

  /// Admin: geprüfte Infos eines Gewässers ganz entfernen.
  Future<void> gepruefteInfosLoeschen(String gewaesserId) =>
      _db.doc('gepruefte_infos/$gewaesserId').delete();

  /// IDs der Gewässer, bei denen Angler [fischId] eingetragen haben (geprüft).
  Future<Set<String>> gewaesserMitFischLautInfos(String fischId) async {
    final s = await _db
        .collection('gepruefte_infos')
        .where('fische', arrayContains: fischId)
        .limit(500)
        .get();
    return {for (final d in s.docs) d.id};
  }

  final _fangCache = <String, Map<String, int>>{};

  /// Gewässernamen, an denen [fischId] schon gefangen wurde (öffentliche Fänge).
  Future<Map<String, int>> gewaesserMitFang(String fischId) async {
    if (_fangCache[fischId] case final c?) return c;
    final s = await _oeff.where('fischId', isEqualTo: fischId).limit(150).get();
    final zaehler = <String, int>{};
    for (final d in s.docs) {
      final g = (d.data()['gewaesser'] as String? ?? '').trim();
      if (g.isNotEmpty) zaehler[g] = (zaehler[g] ?? 0) + 1;
    }
    return _fangCache[fischId] = zaehler;
  }

  // ── Videos (in Teilen, weil ein Dokument max. 1 MB groß sein darf) ──

  static const _videoTeil = 600000;
  final _videoCache = <String, Uint8List>{};

  Future<void> videoSpeichern(
      String fangId, String uid, bool oeffentlich, Uint8List daten) async {
    final teile = (daten.length / _videoTeil).ceil();
    final meta = _db.doc('videos/$fangId');
    await _offline(meta.set({
      'uid': uid,
      'oeffentlich': oeffentlich,
      'teile': teile,
      'groesse': daten.length,
    }));
    for (var i = 0; i < teile; i++) {
      final ende = (i + 1) * _videoTeil;
      await _offline(meta.collection('teile').doc('$i').set({
        'uid': uid,
        'daten': base64Encode(daten.sublist(
            i * _videoTeil, ende > daten.length ? daten.length : ende)),
      }));
    }
    _videoCache[fangId] = daten;
  }

  Future<Uint8List?> videoLaden(String fangId) async {
    if (_videoCache[fangId] case final v?) return v;
    final meta = await _db.doc('videos/$fangId').get();
    final teile = (meta.data()?['teile'] as num?)?.toInt() ?? 0;
    if (teile == 0) return null;
    final bytes = BytesBuilder(copy: false);
    for (var i = 0; i < teile; i++) {
      final t = await _db.doc('videos/$fangId/teile/$i').get();
      bytes.add(base64Decode(t.data()?['daten'] as String? ?? ''));
    }
    return _videoCache[fangId] = bytes.takeBytes();
  }

  Future<void> videoLoeschen(String fangId) async {
    _videoCache.remove(fangId);
    final meta = _db.doc('videos/$fangId');
    // Teile direkt per Nummer löschen: Eine Abfrage auf "teile" würde bei
    // privaten Videos an den Regeln scheitern.
    final DocumentSnapshot<Map<String, dynamic>> info;
    try {
      info = await meta.get();
    } catch (_) {
      return; // gibt es nicht (mehr)
    }
    if (!info.exists) return;
    final teile = (info.data()?['teile'] as num?)?.toInt() ?? 0;
    for (var i = 0; i < teile; i++) {
      await _offline(meta.collection('teile').doc('$i').delete())
          .catchError((_) {});
    }
    await _offline(meta.delete()).catchError((_) {});
  }

  Future<void> videoSichtbarkeit(String fangId, bool oeffentlich) =>
      _offline(_db.doc('videos/$fangId').update({'oeffentlich': oeffentlich}))
          .catchError((_) {});

  // ── Wassertemperatur (von Anglern gemessen) ──

  CollectionReference<Map<String, dynamic>> _messungen(String gewaesserId) =>
      _db.collection('wassertemp/$gewaesserId/messungen');

  Stream<List<Messung>> wassertemperaturen(String gewaesserId) =>
      _messungen(gewaesserId)
          .orderBy('zeit', descending: true)
          .limit(5)
          .snapshots()
          .map((s) => s.docs.map(Messung.new).toList());

  Future<void> wassertemperaturMelden(
          String gewaesserId, String uid, String name, double grad) =>
      _offline(_messungen(gewaesserId).add({
        'uid': uid,
        'nutzerName': name,
        'grad': grad,
        'zeit': FieldValue.serverTimestamp(),
      }));

  Future<void> messungLoeschen(String gewaesserId, String id) =>
      _messungen(gewaesserId).doc(id).delete();

  // ── Gewässer: Bewertungen und aktuelle Fänge ──

  CollectionReference<Map<String, dynamic>> _bewertungen(String gewaesserId) =>
      _db.collection('gewaesser/$gewaesserId/bewertungen');

  /// Eine Bewertung pro Nutzer (Dokument-ID = uid).
  Stream<List<Bewertung>> bewertungen(String gewaesserId) =>
      _bewertungen(gewaesserId)
          .orderBy('erstellt', descending: true)
          .limit(100)
          .snapshots()
          .map((s) => s.docs.map(Bewertung.new).toList());

  Future<void> bewerten(String gewaesserId, String uid, String name,
          int sterne, String tipp) =>
      _offline(_bewertungen(gewaesserId).doc(uid).set({
        'nutzerName': name,
        'sterne': sterne,
        'tipp': tipp,
        'erstellt': FieldValue.serverTimestamp(),
      }));

  Future<void> bewertungLoeschen(String gewaesserId, String uid) =>
      _bewertungen(gewaesserId).doc(uid).delete();

  /// Öffentliche Fänge an einem Gewässer, neueste zuerst.
  /// Die letzten (höchstens 100) öffentlichen Fänge an einem Gewässer.
  Future<List<Fang>> faengeAn(String gewaesserName) async {
    final s = await _oeff
        .where('gewaesser', isEqualTo: gewaesserName)
        .orderBy('datum', descending: true)
        .limit(100)
        .get();
    return s.docs.map((d) => Fang.fromFirestore(d, oeffentlich: true)).toList()
      ..sort((a, b) => b.datum.compareTo(a.datum));
  }

  // ── Ausrüstung (privat) ──

  CollectionReference<Map<String, dynamic>> _ausruestung(String uid) =>
      _db.collection('nutzer/$uid/ausruestung');

  Stream<List<Ausruestung>> ausruestung(String uid) => _ausruestung(uid)
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Ausruestung.ausDoc).toList());

  Future<void> ausruestungSpeichern(String uid, Ausruestung a) => _offline(
      (a.id.isEmpty ? _ausruestung(uid).doc() : _ausruestung(uid).doc(a.id))
          .set({'name': a.name, 'art': a.art, 'notiz': a.notiz}));

  Future<void> ausruestungLoeschen(String uid, String id) =>
      _offline(_ausruestung(uid).doc(id).delete());

  // ── Köder-Box (privat) ──

  CollectionReference<Map<String, dynamic>> _koeder(String uid) =>
      _db.collection('nutzer/$uid/koeder');

  Stream<List<Koeder>> koederBox(String uid) => _koeder(uid)
      .orderBy('name')
      .snapshots()
      .map((s) => s.docs.map(Koeder.ausDoc).toList());

  Future<void> koederSpeichern(String uid, Koeder k) => _offline((k.id.isEmpty
          ? _koeder(uid).doc()
          : _koeder(uid).doc(k.id))
      .set(k.daten()));

  Future<void> koederLoeschen(String uid, String id) =>
      _offline(_koeder(uid).doc(id).delete());

  // ── Angel-Ausflüge (privat) ──

  CollectionReference<Map<String, dynamic>> _ausfluege(String uid) =>
      _db.collection('nutzer/$uid/ausfluege');

  Stream<List<Ausflug>> ausfluege(String uid) => _ausfluege(uid)
      .orderBy('start', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Ausflug.ausDoc).toList());

  Future<void> ausflugSpeichern(String uid, Ausflug a) => _offline(
      (a.id.isEmpty ? _ausfluege(uid).doc() : _ausfluege(uid).doc(a.id))
          .set(a.daten()));

  Future<void> ausflugLoeschen(String uid, String id) =>
      _offline(_ausfluege(uid).doc(id).delete());

  // ── Vereins-Termine (nur der Admin schreibt) ──

  Stream<List<Eintrag>> vereinsTermine(String vereinId) => _db
      .collection('vereine/$vereinId/termine')
      .orderBy('erstellt')
      .snapshots()
      .map((s) => s.docs.map(Eintrag.new).toList());

  Future<void> vereinsTerminAnlegen(String vereinId, String text, String datum) =>
      _db.collection('vereine/$vereinId/termine').add({
        'text': text,
        'bezug': datum,
        'erstellt': FieldValue.serverTimestamp(),
      });

  Future<void> vereinsTerminLoeschen(String vereinId, String id) =>
      _db.doc('vereine/$vereinId/termine/$id').delete();

  // ── Blockieren ──

  CollectionReference<Map<String, dynamic>> _blockiert(String uid) =>
      _db.collection('nutzer/$uid/blockiert');

  /// uid → @Name der blockierten Nutzer.
  Stream<Map<String, String>> blockiert(String uid) =>
      _blockiert(uid).snapshots().map((s) => {
            for (final d in s.docs) d.id: d.data()['name'] as String? ?? '',
          });

  Future<void> blockieren(String uid, String andere, String name) async {
    await _offline(_blockiert(uid).doc(andere).set({'name': name}));
    // Blockierte sind auch keine Freunde mehr.
    await _offline(_freunde(uid).doc(andere).delete());
  }

  Future<void> entblocken(String uid, String andere) =>
      _offline(_blockiert(uid).doc(andere).delete());

  // ── Wünsche ──

  CollectionReference<Map<String, dynamic>> get _wuensche =>
      _db.collection('wuensche');

  Future<void> wunschSenden({
    required String uid,
    required String nutzerName,
    required String text,
  }) =>
      _wuensche.add({
        'uid': uid,
        'nutzerName': nutzerName,
        'text': text,
        'status': 'neu',
        'erstellt': FieldValue.serverTimestamp(),
      });

  /// Eigene Wünsche – oder alle, wenn [admin] true ist.
  Stream<List<Eintrag>> wuensche({required String uid, required bool admin}) {
    final abfrage = admin
        ? _wuensche.orderBy('erstellt', descending: true).limit(200)
        : _wuensche.where('uid', isEqualTo: uid);
    return abfrage.snapshots().map((s) => s.docs.map(Eintrag.new).toList()
      ..sort((a, b) => b.erstellt.compareTo(a.erstellt)));
  }

  Future<void> wunschBeantworten(String id, {String? status, String? antwort}) =>
      _wuensche.doc(id).update({
        'status': ?status,
        'antwort': ?antwort,
      });

  Future<void> wunschLoeschen(String id) => _wuensche.doc(id).delete();

  /// Alle Meldungen (nur für den Administrator lesbar).
  Stream<List<Eintrag>> meldungen() => _db
      .collection('meldungen')
      .orderBy('erstellt', descending: true)
      .limit(200)
      .snapshots()
      .map((s) => s.docs.map(Eintrag.new).toList());

  Future<void> meldungLoeschen(String id) =>
      _db.doc('meldungen/$id').delete();

  /// Meldung an den Betreiber (falsche Infos, neues Gewässer, Missbrauch).
  Future<void> melden({
    required String uid,
    required String typ,
    required String bezug,
    required String text,
  }) =>
      _db.collection('meldungen').add({
        'uid': uid,
        'typ': typ,
        'bezug': bezug,
        'text': text,
        'erstellt': FieldValue.serverTimestamp(),
      });

  /// Entfernt alle Daten eines Nutzers (vor dem Löschen des Kontos).
  Future<void> allesLoeschen(String uid, String? name) async {
    // Jede Löschung einzeln absichern: Ein fehlendes Dokument oder eine
    // abgelehnte Regel darf das Konto-Löschen nicht abbrechen.
    Future<void> weg(Future<void> f) => f.catchError((_) {});
    Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> holen(
            Query<Map<String, dynamic>> q) =>
        q.get().then((s) => s.docs, onError: (_) => <QueryDocumentSnapshot<Map<String, dynamic>>>[]);

    if (name == null) {
      try {
        final ich = await _db.doc('nutzer/$uid').get();
        name = ich.data()?['name'] as String?;
      } catch (_) {}
    }
    await weg(_ranglisteEntfernen(uid));
    await weg(wettfischenDienst.allesLoeschen(uid));
    await weg(vereinsDienst.allesLoeschen(uid));

    // Freundschaften auf beiden Seiten
    for (final f in await holen(_freunde(uid))) {
      await weg(_db.doc('nutzer/${f.id}/freunde/$uid').delete());
    }
    for (final sammlung in [_fangorte(uid), _aktivitaeten(uid), _freunde(uid),
        _koeder(uid), _ausfluege(uid), _blockiert(uid), _ausruestung(uid),
        _anfragen(uid)]) {
      for (final d in await holen(sammlung)) {
        await weg(d.reference.delete());
      }
    }

    // Eigene Kommentare, Wassertemperaturen und Bewertungen überall
    for (final d in await holen(
        _db.collectionGroup('kommentare').where('uid', isEqualTo: uid))) {
      await weg(d.reference.delete());
    }
    for (final d in await holen(
        _db.collectionGroup('messungen').where('uid', isEqualTo: uid))) {
      await weg(d.reference.delete());
    }
    if (name != null) {
      for (final d in await holen(_db
          .collectionGroup('bewertungen')
          .where('nutzerName', isEqualTo: name))) {
        if (d.id == uid) await weg(d.reference.delete());
      }
    }

    // Angeltage: eigene löschen, bei anderen Zusage und Fahrt austragen
    for (final t in await holen(_db.collection('treffen').limit(500))) {
      final daten = t.data();
      if (daten['uid'] == uid) {
        await weg(t.reference.delete());
      } else if ((daten['zusagen'] as Map?)?.containsKey(uid) == true ||
          (daten['fahrten'] as Map?)?.containsKey(uid) == true) {
        await weg(t.reference.update({
          'zusagen.$uid': FieldValue.delete(),
          'fahrten.$uid': FieldValue.delete(),
        }));
      }
    }
    for (final w in await holen(
        _db.collection('wuensche').where('uid', isEqualTo: uid))) {
      if (w.data()['status'] == 'neu') await weg(w.reference.delete());
    }

    // Fänge mit Kommentaren, Fotos und Videos
    final oeff = await holen(_oeff.where('uid', isEqualTo: uid));
    final privat = await holen(_privat(uid));
    for (final doc in oeff) {
      for (final k in await holen(doc.reference.collection('kommentare'))) {
        await weg(k.reference.delete());
      }
    }
    for (final doc in [...oeff, ...privat]) {
      if (doc.data()['hatFoto'] == true) {
        await weg(_fotos.doc(doc.id).delete());
      }
      if (doc.data()['hatVideo'] == true) await weg(videoLoeschen(doc.id));
      await weg(doc.reference.delete());
    }
    if (name != null) {
      await weg(_db.doc('namen/${name.toLowerCase()}').delete());
    }
    await weg(gewaesserTipps.alleLoeschen(uid));
    await weg(_db.doc('nutzer/$uid').delete());
  }
}
