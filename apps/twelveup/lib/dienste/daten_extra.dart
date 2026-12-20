import 'dart:math';

import '../konfig/werte.dart';
import '../modelle/modelle.dart';
import 'daten.dart';
import 'filter.dart';

/// Shop-Artikel für Profil- und App-Seiten. Nur Aussehen, kein Vorteil.
class ShopArtikel {
  const ShopArtikel(this.id, this.titel, this.art, this.preis);

  final String id;
  final String titel;

  /// 'hintergrund' oder 'rahmen'.
  final String art;

  /// 0 = gratis.
  final int preis;
}

const shop = [
  ShopArtikel('keiner', 'Kein Effekt', 'hintergrund', 0),
  ShopArtikel('waben', 'Waben', 'hintergrund', 0),
  ShopArtikel('punkte', 'Schwebende Punkte', 'hintergrund', 0),
  ShopArtikel('sterne', 'Sternenhimmel', 'hintergrund', 150),
  ShopArtikel('wellen', 'Wellen', 'hintergrund', 150),
  ShopArtikel('gluehwuermchen', 'Glühwürmchen', 'hintergrund', 250),
  ShopArtikel('konfetti', 'Konfetti', 'hintergrund', 300),
  ShopArtikel('polarlicht', 'Polarlicht', 'hintergrund', 400),
  ShopArtikel('keiner', 'Kein Rahmen', 'rahmen', 0),
  ShopArtikel('ring', 'Einfacher Ring', 'rahmen', 0),
  ShopArtikel('doppelt', 'Doppelring', 'rahmen', 100),
  ShopArtikel('honig', 'Honigring', 'rahmen', 200),
  ShopArtikel('regenbogen', 'Regenbogen', 'rahmen', 350),
  ShopArtikel('leuchten', 'Leuchtend (Pro)', 'rahmen', -1),
];

/// Wochen-Challenges: werden aus den Buchungen der Woche gezählt.
class Challenge {
  const Challenge(this.id, this.titel, this.grund, this.ziel);

  final String id;
  final String titel;

  /// Buchungsgrund, der zählt.
  final String grund;
  final int ziel;
}

const challengeVorlagen = [
  Challenge('schnell5', '5 Schnelltests machen', 'Schnelltest', 5),
  Challenge('schnell10', '10 Schnelltests machen', 'Schnelltest', 10),
  Challenge('gruppe5', '5 Tage im Schwarm alles schaffen', 'Schwarm', 5),
  Challenge(
    'sechzehn5',
    '5 Tage in der 16-Tage-Liste testen',
    '16-Tage-Test',
    5,
  ),
  Challenge('beta2', '2 Beta-Feedbacks bestätigt bekommen', 'Beta-Feedback', 2),
  Challenge('bug1', 'Einen echten Bug finden', 'Bug', 1),
  Challenge('abstimmen3', 'Bei 3 Store-Umfragen abstimmen', 'Abstimmung', 3),
  Challenge('uebersetzen1', 'Eine Übersetzung beisteuern', 'Übersetzung', 1),
];

const spezialgebiete = [
  'Spiele',
  'Tablet',
  'Barrierefreiheit',
  'Altes Handy',
  'Design-Feedback',
  'Fehler finden',
  'Übersetzen',
  'Langzeit-Tester',
];

/// Android-API-Level → Android-Version.
String androidVersion(int api) => switch (api) {
  >= 36 => '16',
  35 => '15',
  34 => '14',
  33 => '13',
  32 || 31 => '12',
  30 => '11',
  29 => '10',
  28 => '9',
  0 => '?',
  _ => '< 9',
};

extension DatenExtra on Daten {
  String _neueId(String p) => '$p${DateTime.now().microsecondsSinceEpoch}';

  // ── Ausgeflogen ──────────────────────────────────────────────────

  bool _fremdUndSichtbar(AppEintrag a) =>
      !a.entfernt &&
      a.produktionszugang &&
      a.besitzerId != Daten.ichId &&
      !ich.blockiert.contains(a.besitzerId);

  List<AppEintrag> get schaufenster => [
    for (final a in apps.values)
      if (!a.entfernt &&
          a.produktionszugang &&
          (a.schaufensterBisTag ?? -1) >= heute)
        a,
  ];

  List<AppEintrag> get betaApps => [
    for (final a in apps.values)
      if (_fremdUndSichtbar(a) && a.betaAktiv) a,
  ];

  List<AppEintrag> get updateApps => [
    for (final a in apps.values)
      if (_fremdUndSichtbar(a) && a.updateTestAktiv) a,
  ];

  String? betaStarten(AppEintrag a, int betrag) {
    if (betrag > ich.punkte) return 'Nicht genug Punkte.';
    if (betrag < Werte.betaKostenProTag) return 'Mindestens {n} Punkte.';
    buchen(ich, -betrag, 'Beta-Guthaben');
    a.betaGuthaben += betrag;
    a.betaAktiv = true;
    speichern();
    return null;
  }

  void betaStoppen(AppEintrag a) {
    if (a.betaGuthaben > 0) buchen(ich, a.betaGuthaben, 'Guthaben zurück');
    a.betaGuthaben = 0;
    a.betaAktiv = false;
    speichern();
  }

  void updateTestSetzen(AppEintrag a, {required bool an, String hinweis = ''}) {
    a.updateTestAktiv = an;
    a.updateHinweis = Filter.saeubern(hinweis);
    speichern();
  }

  String? schaufensterBuchen(AppEintrag a) {
    final k = kosten(Werte.schaufensterProWoche);
    if (k > ich.punkte) return 'Nicht genug Punkte.';
    buchen(ich, -k, 'Schaufenster');
    final start = max(heute, (a.schaufensterBisTag ?? heute - 1) + 1);
    a.schaufensterBisTag = start + 6;
    speichern();
    return null;
  }

  /// Gibt einen Fehlertext zurück, wenn der Müll-Filter anschlägt.
  String? betaFeedbackSenden(
    AppEintrag a,
    String text, {
    required bool update,
  }) {
    final grund = Filter.muell(
      text,
      mindestZeichen: Werte.feedbackMindestZeichen,
    );
    if (grund != null) return grund;
    if (a.betaFeedback.any(
      (f) => f.vonId == Daten.ichId && f.tag == heute && f.update == update,
    )) {
      return 'Heute hast du schon Feedback zu dieser App geschickt.';
    }
    a.betaFeedback.add(
      BetaFeedback(
        id: _neueId('bf'),
        vonId: Daten.ichId,
        text: Filter.saeubern(text.trim()),
        tag: heute,
        update: update,
      ),
    );
    speichern();
    return null;
  }

  /// Entwickler bestätigt oder lehnt Feedback ab. Nur bestätigtes zählt.
  void feedbackPruefen(BetaFeedback f, {required bool ok}) {
    if (f.status != PruefStatus.offen) return;
    f.status = ok ? PruefStatus.bestaetigt : PruefStatus.abgelehnt;
    final p = profile[f.vonId];
    if (ok && p != null) {
      buchen(
        p,
        f.update ? Werte.updateTestPunkte : Werte.betaFeedbackPunkte,
        'Beta-Feedback',
      );
    }
    speichern();
  }

  List<BetaFeedback> meinBetaFeedback(AppEintrag a) =>
      a.betaFeedback.where((f) => f.vonId == Daten.ichId).toList();

  // ── Bug-Board ────────────────────────────────────────────────────

  void bugMelden(AppEintrag a, String text, String? bild) {
    final t = Filter.saeubern(text.trim());
    if (t.isEmpty) return;
    a.bugs.add(
      Bug(
        id: _neueId('b'),
        vonId: Daten.ichId,
        text: t,
        tag: heute,
        bild: bild,
      ),
    );
    speichern();
  }

  void bugPruefen(Bug b, {required bool echt}) {
    if (b.status != PruefStatus.offen) return;
    b.status = echt ? PruefStatus.bestaetigt : PruefStatus.abgelehnt;
    final p = profile[b.vonId];
    if (echt && p != null) {
      buchen(p, Werte.bugPunkte, 'Bug');
      p.absturzMeldungen++;
      if (p.absturzMeldungen >= 5) p.abzeichen.add('bugJaeger');
    }
    speichern();
  }

  void bugBehoben(Bug b) {
    b.behoben = true;
    speichern();
  }

  // ── Store-Umfrage ────────────────────────────────────────────────

  void umfrageErstellen(
    AppEintrag a,
    String frage,
    String optA,
    String optB,
    String? bildA,
    String? bildB,
  ) {
    a.umfrage = Umfrage(
      frage: Filter.saeubern(frage),
      a: Filter.saeubern(optA),
      b: Filter.saeubern(optB),
      bildA: bildA,
      bildB: bildB,
    );
    speichern();
  }

  void abstimmen(AppEintrag a, {required bool fuerA}) {
    final u = a.umfrage;
    if (u == null ||
        u.hatAbgestimmt(Daten.ichId) ||
        a.besitzerId == Daten.ichId) {
      return;
    }
    (fuerA ? u.stimmenA : u.stimmenB).add(Daten.ichId);
    buchen(ich, Werte.abstimmungPunkte, 'Abstimmung');
    speichern();
  }

  List<AppEintrag> get offeneUmfragen => [
    for (final a in apps.values)
      if (!a.entfernt &&
          a.umfrage != null &&
          a.besitzerId != Daten.ichId &&
          !a.umfrage!.hatAbgestimmt(Daten.ichId))
        a,
  ];

  // ── Übersetzungs-Tausch ──────────────────────────────────────────

  void uebersetzungSuchen(AppEintrag a, Set<String> sprachen) {
    a.uebersetzungGesucht
      ..clear()
      ..addAll(sprachen);
    speichern();
  }

  void uebersetzungSenden(AppEintrag a, String sprache, String text) {
    final t = Filter.saeubern(text.trim());
    if (t.isEmpty) return;
    a.uebersetzungen.add(
      Uebersetzung(
        id: _neueId('u'),
        vonId: Daten.ichId,
        sprache: sprache,
        text: t,
      ),
    );
    speichern();
  }

  void uebersetzungPruefen(Uebersetzung u, AppEintrag a, {required bool ok}) {
    if (u.status != PruefStatus.offen) return;
    u.status = ok ? PruefStatus.bestaetigt : PruefStatus.abgelehnt;
    final p = profile[u.vonId];
    if (ok && p != null) {
      buchen(p, Werte.uebersetzungPunkte, 'Übersetzung');
      a.uebersetzungGesucht.remove(u.sprache);
    }
    speichern();
  }

  List<AppEintrag> get uebersetzungGesuchtApps => [
    for (final a in apps.values)
      if (!a.entfernt &&
          a.besitzerId != Daten.ichId &&
          a.uebersetzungGesucht.isNotEmpty)
        a,
  ];

  // ── Ablehnungs-Wiki ──────────────────────────────────────────────

  void wikiEintragen(String grund, String loesung) {
    final g = Filter.saeubern(grund.trim());
    if (g.isEmpty) return;
    wiki.add(
      WikiEintrag(
        id: _neueId('w'),
        vonId: Daten.ichId,
        grund: g,
        loesung: Filter.saeubern(loesung.trim()),
        tag: heute,
      ),
    );
    speichern();
  }

  void wikiHilfreich(WikiEintrag w) {
    if (!w.hilfreich.add(Daten.ichId)) w.hilfreich.remove(Daten.ichId);
    speichern();
  }

  // ── Mentoren und Einladungen ─────────────────────────────────────

  List<Profil> get mentoren => [
    for (final p in profile.values)
      if (p.mentor && p.id != Daten.ichId) p,
  ];

  bool get kannMentorSein => apps.values.any(
    (a) => a.besitzerId == Daten.ichId && a.produktionszugang,
  );

  void mentorWaehlen(AppEintrag a, String mentorId) {
    a.mentorId = mentorId;
    speichern();
  }

  void mentorBonusPruefen(AppEintrag a) {
    final m = a.mentorId == null ? null : profile[a.mentorId];
    if (m == null || a.mentorBonusBezahlt) return;
    a.mentorBonusBezahlt = true;
    buchen(m, Werte.mentorBonus, 'Mentor');
  }

  String einladungscode(Profil p) {
    final basis = p.id == Daten.ichId ? (geraeteId ?? 'ich') : p.id;
    final h = basis.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0xFFFFFF);
    return 'BEE-${h.toRadixString(36).toUpperCase().padLeft(5, '0')}';
  }

  String? codeEinloesen(String code) {
    if (ich.eingeladenVon != null) return 'Du hast schon einen Code eingelöst.';
    final c = code.trim().toUpperCase();
    for (final p in profile.values) {
      if (p.id != Daten.ichId && einladungscode(p) == c) {
        ich.eingeladenVon = p.id;
        speichern();
        return null;
      }
    }
    return 'Diesen Code gibt es nicht.';
  }

  /// Bonus für beide, sobald der Eingeladene einen Test ganz durchhält.
  void einladungsBonusPruefen(Profil p, int tag) {
    final von = p.eingeladenVon == null ? null : profile[p.eingeladenVon];
    if (von == null || p.einladungsBonusBezahlt) return;
    p.einladungsBonusBezahlt = true;
    buchen(p, Werte.einladungBonus, 'Einladung', tag: tag);
    buchen(von, Werte.einladungBonus, 'Einladung', tag: tag);
  }

  // ── Wochen-Challenges ────────────────────────────────────────────

  int get woche => (heute + 3) ~/ 7;

  List<Challenge> get challengesDieseWoche {
    final z = Random(woche);
    final l = [...challengeVorlagen]..shuffle(z);
    return l.take(3).toList();
  }

  int challengeStand(Challenge c) {
    final start = woche * 7 - 3;
    return buchungen
        .where(
          (b) =>
              b.profilId == Daten.ichId &&
              b.betrag > 0 &&
              b.tag >= start &&
              b.tag < start + 7 &&
              (b.grund == c.grund ||
                  (c.grund == 'Schwarm' && b.grund == 'Gruppe')),
        )
        .length;
  }

  bool challengeAbgeholt(Challenge c) =>
      ich.challenges['$woche']?.contains(c.id) ?? false;

  void challengeAbholen(Challenge c) {
    if (challengeAbgeholt(c) || challengeStand(c) < c.ziel) return;
    ich.challenges.putIfAbsent('$woche', () => {}).add(c.id);
    ich.challenges.removeWhere(
      (k, _) => int.tryParse(k) != null && int.parse(k) < woche - 8,
    );
    buchen(ich, Werte.challengeBonus, 'Challenge');
    speichern();
  }

  // ── Shop und Gestaltung ──────────────────────────────────────────

  bool besitzt(ShopArtikel s) =>
      s.preis == 0 ||
      ich.gekauft.contains('${s.art}:${s.id}') ||
      (s.preis < 0 && ich.pro);

  String? kaufen(ShopArtikel s) {
    if (besitzt(s)) return null;
    if (s.preis < 0) return 'Nur mit Pro.';
    if (ich.punkte < s.preis) return 'Nicht genug Punkte.';
    buchen(ich, -s.preis, 'Shop');
    ich.gekauft.add('${s.art}:${s.id}');
    speichern();
    return null;
  }

  // ── Geräte-Übersicht ─────────────────────────────────────────────

  /// Alle festen Tester einer App (Schwarm + 16-Tage-Liste).
  Set<String> testerVon(AppEintrag a) {
    final ids = <String>{...a.sechzehnTester};
    for (final g in gruppen.values) {
      if (g.mitglieder.any((m) => m.appId == a.id)) {
        ids.addAll(g.aktive.map((m) => m.profilId));
      }
    }
    ids.remove(a.besitzerId);
    return ids;
  }

  /// Android-Version → Anzahl Tester.
  Map<String, int> geraeteUebersicht(AppEintrag a) {
    final r = <String, int>{};
    for (final id in testerVon(a)) {
      final p = profile[id];
      if (p == null) continue;
      final v = androidVersion(p.android);
      r[v] = (r[v] ?? 0) + 1;
    }
    return r;
  }

  // ── Tagesende ────────────────────────────────────────────────────

  void tagExtra(int tag) {
    for (final a in apps.values) {
      if (a.betaAktiv) {
        if (a.betaGuthaben >= Werte.betaKostenProTag) {
          a.betaGuthaben -= Werte.betaKostenProTag;
        } else {
          a.betaAktiv = false;
        }
      }
    }
    // Joker für lange Serien.
    if (ich.serie > 0 &&
        ich.serie % Werte.jokerSerie == 0 &&
        ich.joker < Werte.jokerMax) {
      ich.joker++;
    }
  }
}
