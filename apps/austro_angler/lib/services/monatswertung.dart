import 'package:cloud_firestore/cloud_firestore.dart';

import 'fang_dienst.dart';

/// Monatswertung mit Gewinnen (ab 1.1).
///
/// * Eine Rangliste nach Punkten (siehe `punkte.dart`), fair über alle Länder.
/// * Jeden Monat ein Thema passend zur Jahreszeit.
/// * Die Stufe (Bronze/Silber/Gold) wird erst am Monatsende festgelegt –
///   nach Zahl der Teilnehmer und Stärke der Fänge.
/// * Gewinne für Platz 1–3, 4–5, 6–10 und 11–50, jeden Monat anders.
/// * Der Admin prüft die Top 10 (Foto) und vergibt dann mit einem Knopf.
///
/// Gespeichert wird nur in `konfig/…` (lesen: alle, schreiben: Admin) –
/// dafür sind keine neuen Firestore-Regeln nötig.

class Monatsthema {
  const Monatsthema(this.emoji, this.titel, this.text);
  final String emoji;
  final String titel;
  final String text;
}

/// Eingebaute Themen pro Monat. Der Admin kann sie in `konfig/gewinne`
/// (Feld `themen.{yyyy-mm}`) überschreiben.
const monatsthemen = <int, Monatsthema>{
  1: Monatsthema('❄️', 'Eis & Winterruhe', 'Im Jänner zu fangen ist schwer – Wintermonate geben mehr Punkte.'),
  2: Monatsthema('🧊', 'Letzte Kälte', 'Aalrutte, Hecht im Winter, Forellen in offenen Gewässern.'),
  3: Monatsthema('🌱', 'Frühlingserwachen', 'Das Wasser wird wärmer – die ersten Raubfische werden aktiv.'),
  4: Monatsthema('🌸', 'Aprilwetter', 'Wechselhaftes Wetter, beißfreudige Friedfische.'),
  5: Monatsthema('🌿', 'Raubfisch-Start', 'Viele Schonzeiten enden – Hecht, Zander und Co.'),
  6: Monatsthema('☀️', 'Sommeranfang', 'Lange Abende am Wasser, Karpfen und Schleien.'),
  7: Monatsthema('🏖️', 'Hochsommer', 'Früh und spät fischen – mittags ist es zu heiß.'),
  8: Monatsthema('🌙', 'Sommernächte', 'Nachtangeln auf Aal und Wels.'),
  9: Monatsthema('🍂', 'Herbstbeginn', 'Barsche und Hechte fressen sich Reserven an.'),
  10: Monatsthema('🎃', 'Goldener Oktober', 'Die beste Raubfischzeit des Jahres.'),
  11: Monatsthema('🌫️', 'Nebel am Wasser', 'Langsam fischen, tief und am Grund.'),
  12: Monatsthema('🎄', 'Winterzauber', 'Kalte Tage, ruhige Gewässer – jeder Fang zählt mehr.'),
};

enum Stufe {
  bronze('🥉', 'Bronze'),
  silber('🥈', 'Silber'),
  gold('🥇', 'Gold');

  const Stufe(this.emoji, this.name);
  final String emoji;
  final String name;
}

/// Mindestpunkte, damit ein Platz Gewinne bekommt (kein Gewinn für einen
/// einzigen kleinen Fang).
int mindestPunkte(int platz) => switch (platz) {
      <= 3 => 150,
      <= 10 => 80,
      _ => 30,
    };

/// Stufe am Monatsende: viele Teilnehmer und starke Fänge → Gold.
Stufe stufeBerechnen(int teilnehmer, List<int> top10Punkte) {
  final schnitt = top10Punkte.isEmpty
      ? 0
      : top10Punkte.reduce((a, b) => a + b) / top10Punkte.length;
  if (teilnehmer >= 100 && schnitt >= 300) return Stufe.gold;
  if (teilnehmer >= 25 && schnitt >= 150) return Stufe.silber;
  return Stufe.bronze;
}

/// Gruppe eines Platzes: 0 = 1–3, 1 = 4–5, 2 = 6–10, 3 = 11–50, sonst -1.
int gruppe(int platz) => switch (platz) {
      >= 1 && <= 3 => 0,
      4 || 5 => 1,
      >= 6 && <= 10 => 2,
      >= 11 && <= 50 => 3,
      _ => -1,
    };

const gruppenNamen = ['Platz 1–3', 'Platz 4–5', 'Platz 6–10', 'Platz 11–50'];

/// Premium-Tage je Gruppe und Stufe (Bronze, Silber, Gold).
const _premiumTage = [
  [90, 180, 365],
  [31, 62, 93],
  [7, 14, 31],
  [0, 3, 7],
];

int premiumTage(int platz, Stufe s) {
  final g = gruppe(platz);
  return g < 0 ? 0 : _premiumTage[g][s.index];
}

/// Sammelstücke je Gruppe. Trophäe, Abzeichen und Saison-Design tragen
/// das Emoji des Monatsthemas ([t]).
List<String> sammelstuecke(int platz, Monatsthema t) => switch (gruppe(platz)) {
      0 => [
          '🏆 Monats-Trophäe',
          '👑 Titel „Angler des Monats“ am Namen',
          '🎴 Sammelkarte des Fangs',
          '🖼️ Saison-Design: Rahmen, App-Symbol und Karten-Marker',
        ],
      1 => [
          '🏅 Monats-Abzeichen',
          '🎴 Sammelkarte des Fangs',
          '🖼️ Saison-Rahmen',
        ],
      2 => ['🏅 Monats-Abzeichen', '🖼️ Saison-Rahmen'],
      3 => ['🎖️ Teilnehmer-Abzeichen', '✨ Bonus-XP für die Angel-Karriere'],
      _ => const [],
    };

class Sieger {
  Sieger(this.uid, this.name, this.platz, this.punkte);
  Sieger.json(Map m)
      : uid = m['uid'] as String? ?? '',
        name = m['name'] as String? ?? '',
        platz = (m['platz'] as num?)?.toInt() ?? 0,
        punkte = (m['punkte'] as num?)?.toInt() ?? 0;
  final String uid;
  final String name;
  final int platz;
  final int punkte;
  Map<String, Object> get json =>
      {'uid': uid, 'name': name, 'platz': platz, 'punkte': punkte};
}

class Monatsergebnis {
  Monatsergebnis(this.monat, this.stufe, this.sieger);
  final String monat;
  final Stufe stufe;
  final List<Sieger> sieger;
}

class MonatsDienst {
  MonatsDienst._();
  static final instanz = MonatsDienst._();

  final _doc = FirebaseFirestore.instance.doc('konfig/gewinne');

  Map<String, dynamic>? _cache;

  Future<Map<String, dynamic>> _daten({bool neu = false}) async {
    if (_cache != null && !neu) return _cache!;
    try {
      return _cache = (await _doc.get()).data() ?? {};
    } catch (_) {
      return _cache = {};
    }
  }

  Future<Monatsthema> thema(DateTime monat) async {
    final m = FangDienst.monatsSchluessel(monat);
    final t = ((await _daten())['themen'] as Map?)?[m] as Map?;
    final standard = monatsthemen[monat.month]!;
    if (t == null) return standard;
    return Monatsthema(t['emoji'] as String? ?? standard.emoji,
        t['titel'] as String? ?? standard.titel, t['text'] as String? ?? '');
  }

  /// Sponsor-Preise, die der Admin für einen Monat eingetragen hat
  /// (Gruppe 0–3 → Text), z. B. „Gutschein Angelgeschäft XY“.
  Future<Map<int, String>> sponsorPreise(DateTime monat) async {
    final m = FangDienst.monatsSchluessel(monat);
    final p = ((await _daten())['sponsor'] as Map?)?[m] as Map?;
    final preise = <int, String>{};
    for (final e in (p ?? const {}).entries) {
      final g = int.tryParse('${e.key}');
      if (g != null) preise[g] = '${e.value}';
    }
    return preise;
  }

  Future<void> sponsorSetzen(DateTime monat, int gruppe, String text) async {
    final m = FangDienst.monatsSchluessel(monat);
    await _doc.set({
      'sponsor': {
        m: {'$gruppe': text}
      }
    }, SetOptions(merge: true));
    _cache = null;
  }

  Future<void> themaSetzen(DateTime monat, Monatsthema t) async {
    final m = FangDienst.monatsSchluessel(monat);
    await _doc.set({
      'themen': {
        m: {'emoji': t.emoji, 'titel': t.titel, 'text': t.text}
      }
    }, SetOptions(merge: true));
    _cache = null;
  }

  /// Fischart für den Titel der Top 10 (z. B. „Hecht-König März“);
  /// leer = „Top 10 März“.
  Future<void> titelFischSetzen(DateTime monat, String fischId) async {
    final m = FangDienst.monatsSchluessel(monat);
    await _doc.set({
      'themen': {
        m: {'fischId': fischId.isEmpty ? FieldValue.delete() : fischId}
      }
    }, SetOptions(merge: true));
    _cache = null;
  }

  /// Ergebnis eines abgeschlossenen Monats (null = noch nicht vergeben).
  Future<Monatsergebnis?> ergebnis(DateTime monat, {bool neu = false}) async {
    final m = FangDienst.monatsSchluessel(monat);
    final e = ((await _daten(neu: neu))['ergebnisse'] as Map?)?[m] as Map?;
    if (e == null) return null;
    return Monatsergebnis(
      m,
      Stufe.values.firstWhere((s) => s.name == e['stufe'],
          orElse: () => Stufe.bronze),
      [for (final s in (e['sieger'] as List? ?? const [])) Sieger.json(s as Map)],
    );
  }

  /// Plätze aus der Monats-Rangliste: nur wer die Mindestpunkte hat.
  static List<Sieger> plaetze(Iterable<RangEintrag> eintraege) {
    final liste = eintraege.where((e) => e.punkte > 0).toList()
      ..sort((a, b) => b.punkte.compareTo(a.punkte));
    // Platz = Rang. Gewinn nur, wenn die Mindestpunkte des Platzes erreicht
    // sind – dann rückt aber niemand mit weniger Punkten nach.
    return [
      for (var i = 0; i < liste.length && i < 50; i++)
        if (liste[i].punkte >= mindestPunkte(i + 1))
          Sieger(liste[i].uid, liste[i].name, i + 1, liste[i].punkte),
    ];
  }

  /// Nur Admin: Monat abschließen – Stufe festlegen, Premium gutschreiben
  /// und Sieger speichern (für Konfetti in der App).
  Future<Monatsergebnis> vergeben(DateTime monat, List<Sieger> sieger,
      int teilnehmer) async {
    final m = FangDienst.monatsSchluessel(monat);
    final stufe = stufeBerechnen(
        teilnehmer, [for (final s in sieger.take(10)) s.punkte]);
    for (final s in sieger) {
      final tage = premiumTage(s.platz, stufe);
      if (tage > 0) {
        await fangDienst.premiumVergeben(s.uid, 'Monatswertung $m, Platz ${s.platz}',
            tage: tage);
      }
    }
    await _doc.set({
      'ergebnisse': {
        m: {
          'stufe': stufe.name,
          'teilnehmer': teilnehmer,
          'sieger': [for (final s in sieger) s.json],
          'vergeben': FieldValue.serverTimestamp(),
        }
      }
    }, SetOptions(merge: true));
    _cache = null;
    return Monatsergebnis(m, stufe, sieger);
  }

  /// Alle Monats-Trophäen eines Anglers (für das Profil).
  Future<List<(String, Sieger, Stufe)>> trophaeen(String uid) async {
    final e = ((await _daten())['ergebnisse'] as Map?) ?? const {};
    final liste = <(String, Sieger, Stufe)>[];
    for (final m in e.entries) {
      final daten = m.value as Map;
      final stufe = Stufe.values.firstWhere((s) => s.name == daten['stufe'],
          orElse: () => Stufe.bronze);
      for (final s in (daten['sieger'] as List? ?? const [])) {
        final sieger = Sieger.json(s as Map);
        if (sieger.uid == uid) liste.add((m.key as String, sieger, stufe));
      }
    }
    liste.sort((a, b) => b.$1.compareTo(a.$1));
    return liste;
  }
}

final monatsDienst = MonatsDienst.instanz;
