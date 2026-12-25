import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../konfig/werte.dart';
import '../logik/punkte.dart';
import '../modelle/modelle.dart';
import 'daten_extra.dart';
import 'demo.dart';
import 'erinnerung.dart';
import 'filter.dart';
import 'nutzung.dart';
import 'online.dart';
import '../konfig/firebase_konfig.dart';

/// Alle Daten von TwelveUp.
///
/// Solange kein Firebase-Projekt eingerichtet ist, läuft alles lokal im
/// Demo-Modus: andere Nutzer, Apps und Gruppen sind simuliert und testen
/// beim Tageswechsel zufällig mit. Ein Demo-Knopf springt einen Tag weiter.
class Daten extends ChangeNotifier {
  Daten._(this._prefs);

  static const _schluessel = 'twelveup-daten-v1';
  static const ichId = 'ich';

  /// Admin-Code in den Einstellungen. Wird mit Firebase durch eine
  /// Admin-Rolle am Server ersetzt.
  static const adminCode = 'SCHMARRN-12';

  final SharedPreferences _prefs;
  final _zufall = Random();

  final profile = <String, Profil>{};
  final apps = <String, AppEintrag>{};
  final gruppen = <String, Gruppe>{};

  /// Laufende Tests in der 16-Tage-Liste (aller Nutzer).
  final sechzehn = <Teilnahme>[];
  final buchungen = <Buchung>[];

  /// Tag → App-ID → Minuten, die ich die App an diesem Tag getestet habe.
  final testLog = <int, Map<String, int>>{};

  /// Schnelltests, die ich heute gestartet habe (App-ID).
  final schnellOffen = <String>{};

  /// Schnelltests, für die ich schon Punkte bekommen habe (App-ID).
  final schnellErledigt = <String>{};

  int letzterTag = 0;
  int demoVersatz = 0;
  int zuteilungen = 0;
  bool admin = false;
  bool botVerdacht = false;
  bool erinnerung = true;
  String? geraeteId;

  static Future<Daten> laden() async {
    final d = Daten._(await SharedPreferences.getInstance());
    final roh = d._prefs.getString(_schluessel);
    if (roh != null) {
      try {
        d._ausJson(jsonDecode(roh) as Map<String, dynamic>);
      } catch (e) {
        debugPrint('Daten kaputt, starte neu: $e');
        d._leeren();
      }
    }
    final online = FirebaseKonfig.eingerichtet;
    // Wechsel vom Demo- in den Online-Modus: Testdaten verwerfen.
    if (online && d.profile.containsKey('p0')) d._leeren();
    if (d.profile[ichId] == null) {
      if (online) {
        d.profile[ichId] = Profil(
          id: ichId,
          name: 'Bee',
          punkte: Werte.startPunkte,
          vertrauen: Werte.vertrauenStart,
        );
      } else {
        Demo.anlegen(d, d.heute);
      }
      d.letzterTag = d.heute;
    }
    d.geraeteId = await Nutzung.instanz.geraeteId();
    final info = await Nutzung.instanz.geraetInfo();
    if (info != null) {
      d.ich.geraet = info.$1;
      d.ich.android = info.$2;
    }
    if (online) {
      await Online.starten(d);
      d.offeneGruppenSicherstellen();
    }
    d.tageNachholen();
    return d;
  }

  // ── Tag ──────────────────────────────────────────────────────────

  /// Tage seit 1.1.1970 nach Ortszeit (+ Demo-Sprung).
  int get heute {
    final n = DateTime.now();
    return DateTime.utc(
          n.year,
          n.month,
          n.day,
        ).difference(DateTime.utc(1970)).inDays +
        demoVersatz;
  }

  Profil get ich => profile[ichId]!;

  /// Schließt alle Tage ab, die seit dem letzten Öffnen vergangen sind.
  void tageNachholen() {
    var geaendert = false;
    while (letzterTag < heute) {
      _tagAbschliessen(letzterTag);
      letzterTag++;
      geaendert = true;
    }
    if (geaendert) {
      schnellOffen.clear();
      speichern();
    }
  }

  /// Nur im Demo-Modus: einen Tag weiterspringen.
  void demoNaechsterTag() {
    demoVersatz++;
    tageNachholen();
  }

  // ── Speichern ────────────────────────────────────────────────────

  void speichern() {
    _prefs.setString(_schluessel, jsonEncode(_zuJson()));
    notifyListeners();
    Online.aktiv?.geaendert();
  }

  /// Online: Andere haben etwas geändert (kommt über die Listener).
  void vonAussenGeaendert() {
    _prefs.setString(_schluessel, jsonEncode(_zuJson()));
    notifyListeners();
  }

  /// true, wenn Firebase verbunden ist (kein Demo-Modus).
  bool get online => Online.aktiv != null;

  /// Konto löschen: online beim Server, danach lokal alles neu.
  Future<void> kontoLoeschen() async {
    await Online.aktiv?.kontoLoeschen();
    await zuruecksetzen();
  }

  Future<void> zuruecksetzen() async {
    await _prefs.remove(_schluessel);
    _leeren();
    Demo.anlegen(this, heute);
    letzterTag = heute;
    speichern();
  }

  void _leeren() {
    profile.clear();
    apps.clear();
    gruppen.clear();
    sechzehn.clear();
    buchungen.clear();
    testLog.clear();
    schnellOffen.clear();
    schnellErledigt.clear();
    demoVersatz = 0;
    admin = false;
    direkt.clear();
    wiki.clear();
  }

  Map<String, dynamic> _zuJson() => {
    'profile': profile.values.map((p) => p.toJson()).toList(),
    'apps': apps.values.map((a) => a.toJson()).toList(),
    'gruppen': gruppen.values.map((g) => g.toJson()).toList(),
    'sechzehn': sechzehn.map((t) => t.toJson()).toList(),
    'buchungen': buchungen.map((b) => b.toJson()).toList(),
    'testLog': testLog.map((k, v) => MapEntry('$k', v)),
    'schnellOffen': schnellOffen.toList(),
    'schnellErledigt': schnellErledigt.toList(),
    'letzterTag': letzterTag,
    'demoVersatz': demoVersatz,
    'zuteilungen': zuteilungen,
    'admin': admin,
    'botVerdacht': botVerdacht,
    'erinnerung': erinnerung,
    'wiki': wiki.map((w) => w.toJson()).toList(),
    'direkt': direkt.map(
      (k, v) => MapEntry(k, v.map((n) => n.toJson()).toList()),
    ),
  };

  void _ausJson(Map<String, dynamic> j) {
    Map<String, dynamic> m(Object? o) => (o as Map).cast<String, dynamic>();
    for (final p in j['profile'] as List) {
      final x = Profil.fromJson(m(p));
      profile[x.id] = x;
    }
    for (final a in j['apps'] as List) {
      final x = AppEintrag.fromJson(m(a));
      apps[x.id] = x;
    }
    for (final g in j['gruppen'] as List) {
      final x = Gruppe.fromJson(m(g));
      gruppen[x.id] = x;
    }
    sechzehn.addAll([
      for (final t in j['sechzehn'] as List) Teilnahme.fromJson(m(t)),
    ]);
    buchungen.addAll([
      for (final b in j['buchungen'] as List) Buchung.fromJson(m(b)),
    ]);
    for (final e in m(j['testLog']).entries) {
      testLog[int.parse(e.key)] = (e.value as Map).cast<String, int>();
    }
    schnellOffen.addAll((j['schnellOffen'] as List).cast<String>());
    schnellErledigt.addAll((j['schnellErledigt'] as List).cast<String>());
    letzterTag = j['letzterTag'] as int;
    demoVersatz = j['demoVersatz'] as int? ?? 0;
    zuteilungen = j['zuteilungen'] as int? ?? 0;
    admin = j['admin'] as bool? ?? false;
    botVerdacht = j['botVerdacht'] as bool? ?? false;
    erinnerung = j['erinnerung'] as bool? ?? true;
    wiki.addAll(liste(j['wiki'], WikiEintrag.fromJson));
    for (final e in ((j['direkt'] as Map?) ?? {}).entries) {
      direkt[e.key as String] = [
        for (final n in e.value as List) Nachricht.fromJson(m(n)),
      ];
    }
  }

  // ── Punkte ───────────────────────────────────────────────────────

  int kosten(int basis, [Profil? p]) =>
      Regeln.kosten(basis, (p ?? ich).vertrauen);

  /// Bucht Punkte und prüft dabei auf Schummeln (Anti-Cheat).
  void buchen(Profil p, int betrag, String grund, {int? tag}) {
    if (betrag == 0) return;
    // Online schreibt jeder nur sein eigenes Profil. Punkte für andere
    // gehen als Gutschrift raus und werden dort gebucht.
    if (online && p.id != ichId) {
      Online.aktiv?.gutschrift(p.id, betrag, grund);
      return;
    }
    final t = tag ?? heute;
    p.punkte += betrag;
    if (betrag > 0) {
      p.gesamtPunkte += betrag;
      p.monatsPunkte += betrag;
    }
    final b = Buchung(profilId: p.id, betrag: betrag, grund: grund, tag: t);
    final summe =
        buchungen
            .where((x) => x.profilId == p.id && x.tag == t && x.betrag > 0)
            .fold<int>(0, (a, x) => a + x.betrag) +
        max<int>(0, betrag);
    if (Regeln.verdaechtigeTagessumme(summe)) b.verdaechtig = true;
    buchungen.add(b);
    if (buchungen.length > 5000) buchungen.removeRange(0, 1000);
  }

  List<Buchung> get verdaechtigeBuchungen =>
      buchungen.where((b) => b.verdaechtig).toList().reversed.toList();

  // ── Tests erfassen ───────────────────────────────────────────────

  Map<String, int> get heuteGetestet => testLog[heute] ?? {};

  bool heuteGetestetApp(String appId) =>
      (heuteGetestet[appId] ?? 0) >= Werte.tagesMinuten;

  /// Apps, die ich heute testen soll (Gruppe + 16-Tage-Liste).
  List<AppEintrag> get heutigeTests {
    final ids = <String>{};
    for (final g in meineGruppen.where((g) => g.phase == GruppenPhase.aktiv)) {
      final m = g.mitglied(ichId);
      if (m == null || m.raus) continue;
      for (final x in g.aktive) {
        if (x.profilId != ichId && x.appId != null) ids.add(x.appId!);
      }
    }
    for (final t in sechzehn) {
      if (t.profilId == ichId && !t.raus && !t.fertig && t.appId != null) {
        ids.add(t.appId!);
      }
    }
    ids.addAll(schnellOffen.where((id) => !schnellErledigt.contains(id)));
    return [for (final id in ids) ?apps[id]];
  }

  /// Fragt den Nutzungszugriff ab und trägt die Minuten ein.
  Future<void> nutzungAktualisieren() async {
    final zugriff = await Nutzung.instanz.hatZugriff();
    if (ich.nutzungszugriff != zugriff) ich.nutzungszugriff = zugriff;
    if (zugriff) {
      final liste = heutigeTests;
      final minuten = await Nutzung.instanz.minutenHeute([
        for (final a in liste) a.paket,
      ]);
      for (final a in liste) {
        final m = minuten[a.paket];
        if (m != null) _minutenSetzen(a.id, m);
      }
    }
    _schnelltestsPruefen();
    speichern();
    await erinnerungPlanen();
  }

  /// Tägliche Erinnerung, solange Gruppen- oder 16-Tage-Tests laufen.
  Future<void> erinnerungPlanen() => Erinnerung.instanz.planen(
    an: erinnerung,
    offeneTests: heutigeTests.where((a) => !schnellOffen.contains(a.id)).length,
  );

  /// Demo: so tun, als hätte ich die App gerade lange genug getestet.
  void demoGetestet(String appId) {
    final alt = heuteGetestet[appId] ?? 0;
    _minutenSetzen(appId, max(alt, Werte.schnelltestMinuten));
    _schnelltestsPruefen();
    speichern();
  }

  void _minutenSetzen(String appId, int minuten) {
    final tag = testLog.putIfAbsent(heute, () => {});
    tag[appId] = max(tag[appId] ?? 0, minuten);
    testLog.removeWhere((k, _) => k < heute - 40);
  }

  void _schnelltestsPruefen() {
    for (final id in schnellOffen.toList()) {
      if (schnellErledigt.contains(id)) continue;
      if ((heuteGetestet[id] ?? 0) >= Werte.schnelltestMinuten) {
        schnellErledigt.add(id);
        final a = apps[id];
        if (a != null) {
          a.schnellTests++;
          if (a.inSchnell && a.schnellGuthaben <= 0) a.inSchnell = false;
        }
        buchen(ich, Werte.schnelltestPunkte, 'Schnelltest');
        ich.getesteteApps++;
        _abzeichenPruefen(ich);
      }
    }
  }

  // ── Listen ───────────────────────────────────────────────────────

  bool _sichtbar(AppEintrag a) =>
      !a.entfernt &&
      !a.pausiert &&
      !a.produktionszugang &&
      !(profile[a.besitzerId]?.blockiert.contains(ichId) ?? false) &&
      !ich.blockiert.contains(a.besitzerId);

  List<AppEintrag> get schnellListe => [
    for (final a in apps.values)
      if (a.inSchnell && _sichtbar(a) && a.besitzerId != ichId) a,
  ]..sort((x, y) => x.schnellTests.compareTo(y.schnellTests));

  List<AppEintrag> get sechzehnListe => [
    for (final a in apps.values)
      if (a.inSechzehn && _sichtbar(a) && a.besitzerId != ichId) a,
  ]..sort((x, y) => x.sechzehnTester.length.compareTo(y.sechzehnTester.length));

  List<AppEintrag> get meineApps => [
    for (final a in apps.values)
      if (a.besitzerId == ichId && !a.entfernt) a,
  ];

  int get maxEigeneApps =>
      ich.pro ? Werte.eigeneAppsPro : Werte.eigeneAppsGratis;

  /// Random-Knopf für eine Liste.
  AppEintrag? zufallsApp({required bool schnell}) {
    final kandidaten = (schnell ? schnellListe : sechzehnListe).where((a) {
      if (schnell) {
        return !schnellErledigt.contains(a.id) && !schnellOffen.contains(a.id);
      }
      return !a.sechzehnTester.contains(ichId);
    }).toList();
    zuteilungen++;
    return Regeln.zuteilen<AppEintrag>(
      kandidaten,
      tester: (a) => schnell ? a.schnellTests : a.sechzehnTester.length,
      pro: (a) => profile[a.besitzerId]?.pro ?? false,
      zaehler: zuteilungen,
      zufall: _zufall,
    );
  }

  void schnelltestStarten(AppEintrag a) {
    schnellOffen.add(a.id);
    speichern();
  }

  String? sechzehnEintragen(AppEintrag a) {
    if (_gesperrt) return tr0('Du bist gerade gesperrt.');
    if (a.sechzehnTester.contains(ichId)) return null;
    a.sechzehnTester.add(ichId);
    sechzehn.add(Teilnahme(profilId: ichId, appId: a.id, startTag: heute));
    _sechzehnVollPruefen(a);
    speichern();
    return null;
  }

  void sechzehnAustreten(AppEintrag a) {
    for (final t in sechzehn) {
      if (t.profilId == ichId && t.appId == a.id && !t.raus && !t.fertig) {
        t.raus = true;
        buchen(ich, -kosten(Werte.freiwilligAussteigen), 'Ausgestiegen');
        ich.abgesprungen++;
      }
    }
    a.sechzehnTester.remove(ichId);
    speichern();
  }

  Teilnahme? meineSechzehnTeilnahme(String appId) {
    for (final t in sechzehn) {
      if (t.profilId == ichId && t.appId == appId && !t.raus && !t.fertig) {
        return t;
      }
    }
    return null;
  }

  /// Sobald 16 Tester fest dabei sind, verschwindet die App aus der Liste.
  void _sechzehnVollPruefen(AppEintrag a) {
    if (a.inSechzehn && a.sechzehnTester.length >= Werte.gruppenGroesse) {
      a.inSechzehn = false;
    }
  }

  // ── Eigene Apps ──────────────────────────────────────────────────

  String? appEintragen({
    required String name,
    required String paket,
    required Kategorie kategorie,
    required String sprache,
    required bool bleibtInstalliert,
    required String beschreibung,
    required String wasTesten,
  }) {
    if (meineApps.where((a) => !a.produktionszugang).length >= maxEigeneApps) {
      return tr0('Mehr Apps gleichzeitig gibt es mit Pro.');
    }
    if (!RegExp(r'^[a-zA-Z][\w]*(\.[a-zA-Z][\w]*)+$').hasMatch(paket)) {
      return tr0('Der Play-Store-Link sieht nicht richtig aus.');
    }
    if (apps.values.any((a) => a.paket == paket && !a.entfernt)) {
      return tr0('Diese App ist schon eingetragen.');
    }
    final a = AppEintrag(
      id: 'a${DateTime.now().microsecondsSinceEpoch}',
      besitzerId: ichId,
      name: Filter.saeubern(name),
      paket: paket,
      kategorie: kategorie,
      sprache: sprache,
      bleibtInstalliert: bleibtInstalliert,
      beschreibung: Filter.saeubern(beschreibung),
      wasTesten: Filter.saeubern(wasTesten),
      eingetragenTag: heute,
    );
    apps[a.id] = a;
    speichern();
    return null;
  }

  /// Guthaben auf eine Liste einzahlen. Die App erscheint sofort.
  String? guthabenEinzahlen(
    AppEintrag a, {
    required bool schnell,
    required int betrag,
  }) {
    if (betrag <= 0) return null;
    if (betrag > ich.punkte) return tr0('Nicht genug Punkte.');
    buchen(ich, -betrag, schnell ? 'Schnelltest-Guthaben' : '16-Tage-Guthaben');
    if (schnell) {
      a.schnellGuthaben += betrag;
      a.inSchnell = true;
    } else {
      a.sechzehnGuthaben += betrag;
      a.inSechzehn = a.sechzehnTester.length < Werte.gruppenGroesse;
    }
    speichern();
    return null;
  }

  /// Guthaben jederzeit zu 100 % zurückholen.
  void guthabenZurueck(AppEintrag a, {required bool schnell}) {
    final b = schnell ? a.schnellGuthaben : a.sechzehnGuthaben;
    if (b > 0) buchen(ich, b, 'Guthaben zurück');
    if (schnell) {
      a.schnellGuthaben = 0;
      a.inSchnell = false;
    } else {
      a.sechzehnGuthaben = 0;
      a.inSechzehn = false;
    }
    speichern();
  }

  /// Produktionszugang bekommen: App raus aus allen Listen,
  /// Guthaben zurück, Abzeichen „Endlich live“.
  void produktionszugang(AppEintrag a) {
    guthabenZurueck(a, schnell: true);
    guthabenZurueck(a, schnell: false);
    a.produktionszugang = true;
    ich.abzeichen.add('live');
    // Startparty: ein Tag gratis im Schaufenster.
    a.schaufensterBisTag = heute + Werte.startpartySchaufensterTage - 1;
    mentorBonusPruefen(a);
    speichern();
  }

  void appEntfernen(AppEintrag a) {
    guthabenZurueck(a, schnell: true);
    guthabenZurueck(a, schnell: false);
    a.entfernt = true;
    speichern();
  }

  // ── Gruppen ──────────────────────────────────────────────────────

  List<Gruppe> get offeneGruppen => [
    for (final g in gruppen.values)
      if (g.phase == GruppenPhase.sammeln) g,
  ]..sort((a, b) => b.mitglieder.length.compareTo(a.mitglieder.length));

  List<Gruppe> get meineGruppen => [
    for (final g in gruppen.values)
      if (g.mitglied(ichId) != null) g,
  ];

  /// Die fünf Namensreihen für offene Gruppen.
  static const gruppenReihen = [
    'Night Owls',
    'Pixel Pirates',
    'Rubber Ducks',
    'Lazy Llamas',
    'Midnight Snackers',
  ];

  /// Öffnet die nächste Gruppe einer Reihe, z. B. „Night Owls II“.
  Gruppe gruppeOeffnen(String reihe) {
    final hoechste = gruppen.values
        .where((g) => g.serie == reihe)
        .fold<int>(0, (m, g) => max(m, g.nummer));
    final n = hoechste + 1;
    final g = Gruppe(
      id: 'r${reihe.hashCode.abs()}_$n',
      name: '$reihe ${roemisch(n)}',
      serie: reihe,
      nummer: n,
    );
    gruppen[g.id] = g;
    return g;
  }

  /// Jede Reihe hat höchstens eine offene Gruppe. Gibt es gar keine
  /// offene mehr, macht die Reihe mit der ältesten Gruppe eine neue auf.
  void offeneGruppenSicherstellen() {
    if (offeneGruppen.isNotEmpty) return;
    final laufend = [
      for (final r in gruppenReihen)
        (
          r,
          gruppen.values
              .where((g) => g.serie == r)
              .fold<int>(0, (m, g) => max(m, g.startTag ?? 0)),
        ),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    gruppeOeffnen(laufend.first.$1);
  }

  bool get _gesperrt => (ich.gesperrtBisTag ?? -1) >= heute;

  String? gruppeBeitreten(Gruppe g, AppEintrag meineApp) {
    if (_gesperrt) return tr0('Du bist gerade gesperrt.');
    if (ich.zuverlaessigkeit < 70 &&
        ich.durchgehalten + ich.abgesprungen >= 3) {
      return tr0(
        'Deine Zuverlässigkeit ist unter 70 %. Teste erst wieder in den Listen.',
      );
    }
    if (g.mitglied(ichId) != null) return null;
    if (g.mitglieder.length >= Werte.gruppenGroesse) {
      return tr0('Der Schwarm ist voll.');
    }
    final k = kosten(Werte.gruppeBeitreten);
    if (ich.punkte < k) return tr0('Nicht genug Punkte.');
    buchen(ich, -k, 'Gruppe beitreten');
    g.mitglieder.add(
      Teilnahme(profilId: ichId, appId: meineApp.id, startTag: heute),
    );
    _gruppeVollPruefen(g);
    speichern();
    return null;
  }

  String? gruppeErstellen(String name, AppEintrag meineApp) {
    if (_gesperrt) return tr0('Du bist gerade gesperrt.');
    final k = kosten(Werte.gruppeErstellen);
    if (ich.punkte < k) return tr0('Nicht genug Punkte.');
    buchen(ich, -k, 'Gruppe erstellen');
    final g = Gruppe(
      id: 'g${DateTime.now().microsecondsSinceEpoch}',
      name: Filter.saeubern(name.isEmpty ? tr0('Mein Schwarm') : name),
      eigene: true,
      erstellerId: ichId,
    );
    g.mitglieder.add(
      Teilnahme(profilId: ichId, appId: meineApp.id, startTag: heute),
    );
    gruppen[g.id] = g;
    speichern();
    return null;
  }

  void gruppeVerlassen(Gruppe g) {
    final m = g.mitglied(ichId);
    if (m == null) return;
    if (g.phase == GruppenPhase.sammeln) {
      g.mitglieder.remove(m);
      // Verlassen, bevor es losgeht: Beitritt zurück.
      buchen(
        ich,
        kosten(
          g.eigene && g.erstellerId == ichId
              ? Werte.gruppeErstellen
              : Werte.gruppeBeitreten,
        ),
        'Gruppe verlassen',
      );
    } else if (!m.raus && !m.fertig) {
      m.raus = true;
      buchen(ich, -kosten(Werte.freiwilligAussteigen), 'Ausgestiegen');
      ich.abgesprungen++;
    }
    speichern();
  }

  void _gruppeVollPruefen(Gruppe g) {
    if (g.phase == GruppenPhase.sammeln &&
        g.mitglieder.length >= Werte.gruppenGroesse) {
      g.phase = GruppenPhase.aktiv;
      g.startTag = heute + 1;
    }
  }

  /// Tag x von 16 einer aktiven Gruppe (1-basiert), sonst 0.
  int gruppenTag(Gruppe g) => g.startTag == null
      ? 0
      : (heute - g.startTag! + 1).clamp(0, Werte.gruppenTage);

  /// Wie viele Apps der Gruppe ich heute schon getestet habe.
  int heuteGetestetInGruppe(Gruppe g) {
    var n = 0;
    for (final m in g.aktive) {
      if (m.profilId != ichId &&
          m.appId != null &&
          heuteGetestetApp(m.appId!)) {
        n++;
      }
    }
    return n;
  }

  // ── Meldungen, Feedback, Chat ────────────────────────────────────

  void melden(AppEintrag a, MeldeGrund grund, String text) {
    if (a.meldungen.any((m) => m.vonId == ichId && !m.erledigt)) return;
    a.meldungen.add(
      Meldung(
        vonId: ichId,
        grund: grund,
        tag: heute,
        text: Filter.saeubern(text),
      ),
    );
    if (grund == MeldeGrund.absturz) {
      ich.absturzMeldungen++;
      _abzeichenPruefen(ich);
    }
    final verschiedene = a.meldungen
        .where((m) => !m.erledigt)
        .map((m) => m.vonId)
        .toSet();
    if (!a.pausiert && verschiedene.length >= Werte.meldungenBisPause) {
      a.pausiert = true;
      a.pausen++;
      if (a.pausen >= Werte.pausenBisRauswurf) a.entfernt = true;
    }
    speichern();
  }

  /// Entwickler hat die App repariert: Pause aufheben.
  void wiederFreigeben(AppEintrag a) {
    for (final m in a.meldungen) {
      m.erledigt = true;
    }
    a.pausiert = false;
    speichern();
  }

  void feedbackGeben(AppEintrag a, String text) {
    final t = Filter.saeubern(text.trim());
    if (t.isEmpty) return;
    a.feedback.add(Feedback(vonId: ichId, text: t, tag: heute));
    speichern();
  }

  void chatSenden(List<Nachricht> chat, String text) {
    final t = Filter.saeubern(text.trim());
    if (t.isEmpty) return;
    chat.add(
      Nachricht(
        id: 'n${DateTime.now().microsecondsSinceEpoch}',
        vonId: ichId,
        text: t,
        zeit: DateTime.now(),
      ),
    );
    if (chat.length > 300) chat.removeRange(0, chat.length - 300);
    speichern();
  }

  void nachrichtMelden(Nachricht n) {
    n.meldungen.add(ichId);
    speichern();
  }

  bool nachrichtSichtbar(Nachricht n) =>
      n.meldungen.length < Werte.chatMeldungenBisAusblenden &&
      !ich.blockiert.contains(n.vonId);

  void blockieren(String profilId) {
    if (profilId == ichId) return;
    ich.blockiert.add(profilId);
    speichern();
  }

  void entblocken(String profilId) {
    ich.blockiert.remove(profilId);
    speichern();
  }

  /// Direktnachrichten: Schlüssel aus beiden IDs, sortiert.
  final direkt = <String, List<Nachricht>>{};

  /// Ablehnungs-Wiki: Gründe, warum Google Anträge abgelehnt hat.
  final wiki = <WikiEintrag>[];
  List<Nachricht> direktChat(String profilId) {
    final k = ([ichId, profilId]..sort()).join('|');
    return direkt.putIfAbsent(k, () => []);
  }

  // ── Admin ────────────────────────────────────────────────────────

  bool adminFreischalten(String code) {
    admin = code.trim().toUpperCase() == adminCode;
    speichern();
    return admin;
  }

  List<AppEintrag> get gemeldeteApps => [
    for (final a in apps.values)
      if (a.offeneMeldungen > 0 || a.pausiert) a,
  ];

  List<(Nachricht, String)> get gemeldeteNachrichten {
    final r = <(Nachricht, String)>[];
    for (final g in gruppen.values) {
      for (final n in g.chat) {
        if (n.meldungen.isNotEmpty) r.add((n, g.name));
      }
    }
    for (final a in apps.values) {
      for (final n in a.chat) {
        if (n.meldungen.isNotEmpty) r.add((n, a.name));
      }
    }
    return r;
  }

  void nachrichtLoeschen(Nachricht n) {
    for (final g in gruppen.values) {
      g.chat.remove(n);
    }
    for (final a in apps.values) {
      a.chat.remove(n);
    }
    speichern();
  }

  void sperren(String profilId, int tage) {
    final p = profile[profilId];
    if (p == null) return;
    p.gesperrtBisTag = heute + tage;
    speichern();
  }

  int get anzahlMitNutzungszugriff =>
      profile.values.where((p) => p.nutzungszugriff).length;

  // ── Tagesabschluss ───────────────────────────────────────────────

  void _tagAbschliessen(int tag) {
    final log = testLog[tag] ?? {};
    bool ichGetestet(String? appId) =>
        appId != null && (log[appId] ?? 0) >= Werte.tagesMinuten;

    // Gruppen
    for (final g in gruppen.values.toList()) {
      if (g.phase != GruppenPhase.aktiv ||
          g.startTag == null ||
          tag < g.startTag!) {
        continue;
      }
      final aktive = g.aktive.toList();
      for (final m in aktive) {
        if (m.fertig) continue;
        // Online wertet jedes Handy nur sich selbst aus.
        if (online && m.profilId != ichId) continue;
        final p = profile[m.profilId];
        if (p == null) continue;
        final andere = aktive.where((x) => x != m).toList();
        final getestet = m.profilId == ichId
            ? andere.where((x) => ichGetestet(x.appId)).length
            : Demo.botTestet(_zufall, p, andere.length);
        m.getestetProTag[tag] = getestet;
        final e = Regeln.gruppenTag(
          getestet: getestet,
          andere: andere.length,
          strikesBisher: m.strikes,
        );
        _ergebnisAnwenden(p, m, e, tag, 'Gruppe');
      }
      for (final m in g.aktive) {
        final a = m.appId == null ? null : apps[m.appId];
        if (a != null) {
          a.verlauf[tag] = g.aktive.length - 1 + a.sechzehnTester.length;
        }
      }
      if (tag - g.startTag! + 1 >= Werte.gruppenTage) {
        g.phase = GruppenPhase.fertig;
        // Gruppe durch: die nächste Nummer der Reihe macht auf.
        final reihe = g.serie;
        if (reihe != null &&
            !gruppen.values.any(
              (x) => x.serie == reihe && x.phase == GruppenPhase.sammeln,
            )) {
          gruppeOeffnen(reihe);
        }
        for (final m in g.aktive) {
          if (online && m.profilId != ichId) continue;
          final p = profile[m.profilId];
          if (p == null) continue;
          m.fertig = true;
          buchen(
            p,
            Regeln.gruppenBonus(perfekt: m.perfekt),
            'Gruppen-Bonus',
            tag: tag,
          );
          p.vertrauen = Regeln.vertrauenAendern(
            p.vertrauen,
            Werte.vertrauenDurchgehalten,
          );
          p.durchgehalten++;
          einladungsBonusPruefen(p, tag);
          p.getesteteApps += g.aktive.length - 1;
          p.abzeichen.add('durchgehalten');
          _abzeichenPruefen(p);
        }
      }
    }

    // 16-Tage-Liste
    for (final t in sechzehn) {
      if (t.raus || t.fertig || tag < t.startTag) continue;
      if (online && t.profilId != ichId) continue;
      final p = profile[t.profilId];
      final a = apps[t.appId];
      if (p == null || a == null) continue;
      final ok = t.profilId == ichId
          ? ichGetestet(t.appId)
          : Demo.botTestet(_zufall, p, 1) == 1;
      t.getestetProTag[tag] = ok ? 1 : 0;
      final e = Regeln.sechzehnTag(getestet: ok, strikesBisher: t.strikes);
      _ergebnisAnwenden(p, t, e, tag, '16-Tage-Test');
      if (t.raus) a.sechzehnTester.remove(t.profilId);
      if (!t.raus && tag - t.startTag + 1 >= Werte.gruppenTage) {
        t.fertig = true;
        buchen(
          p,
          Regeln.sechzehnBonus(perfekt: t.perfekt),
          '16-Tage-Bonus',
          tag: tag,
        );
        p.vertrauen = Regeln.vertrauenAendern(
          p.vertrauen,
          Werte.vertrauenDurchgehalten,
        );
        p.durchgehalten++;
        einladungsBonusPruefen(p, tag);
        p.getesteteApps++;
        _abzeichenPruefen(p);
      }
    }
    sechzehn.removeWhere((t) => (t.raus || t.fertig) && tag - t.startTag > 40);

    // Listen-Gebühren (online nur für die eigenen Apps)
    for (final a in apps.values.where(
      (a) => !online || a.besitzerId == ichId,
    )) {
      if (a.inSchnell) {
        if (a.schnellGuthaben >= Werte.schnelltestKostenProTag) {
          a.schnellGuthaben -= Werte.schnelltestKostenProTag;
        } else {
          a.inSchnell = false;
        }
      }
      if (a.inSechzehn) {
        if (a.sechzehnGuthaben >= Werte.sechzehnKostenProTag) {
          a.sechzehnGuthaben -= Werte.sechzehnKostenProTag;
        } else {
          a.inSechzehn = false;
        }
      }
      _sechzehnVollPruefen(a);
      a.verlauf.putIfAbsent(tag, () => a.sechzehnTester.length);
    }

    // Serie
    final heutige = log.values.where((m) => m >= Werte.tagesMinuten).length;
    ich.serie = heutige > 0 ? ich.serie + 1 : 0;
    if (ich.serie > 0 && ich.serie % 7 == 0) buchen(ich, 5, 'Serie', tag: tag);
    _abzeichenPruefen(ich);

    // Monatswechsel: Rangliste neu.
    final d = DateTime.utc(1970).add(Duration(days: tag + 1));
    if (d.day == 1) {
      for (final p in profile.values) {
        p.monatsPunkte = 0;
      }
    }

    // Simulierte Nutzer im Demo-Modus.
    tagExtra(tag);
    if (!online) Demo.tagSimulieren(this, _zufall, tag);
    for (final g in gruppen.values) {
      _gruppeVollPruefen(g);
    }
  }

  void _ergebnisAnwenden(
    Profil p,
    Teilnahme m,
    TagesErgebnis e,
    int tag,
    String grund,
  ) {
    // Joker fängt einen Strike ab (nur, solange man nicht rausfliegt).
    if (e.strikes > m.strikes && p.joker > 0) {
      p.joker--;
      m.perfekt = false;
      buchungen.add(
        Buchung(profilId: p.id, betrag: 0, grund: 'Joker', tag: tag),
      );
      return;
    }
    m.strikes = e.strikes;
    if (!e.perfekt) m.perfekt = false;
    if (e.punkte != 0) {
      buchen(p, e.punkte, e.punkte > 0 ? grund : 'Strike', tag: tag);
    }
    if (e.raus) {
      m.raus = true;
      p.vertrauen = Regeln.vertrauenAendern(p.vertrauen, e.vertrauen);
      p.abgesprungen++;
      final rausIn30 = buchungen
          .where(
            (b) =>
                b.profilId == p.id &&
                b.grund == 'Strike' &&
                b.betrag == -Werte.strikeDreiMinus &&
                b.tag > tag - 30,
          )
          .length;
      if (rausIn30 >= 3) p.gesperrtBisTag = tag + 7;
    }
  }

  void _abzeichenPruefen(Profil p) {
    if (p.getesteteApps >= 1) p.abzeichen.add('ersterTest');
    if (p.getesteteApps >= 100) p.abzeichen.add('hundert');
    if (p.absturzMeldungen >= 5) p.abzeichen.add('bugJaeger');
    if (p.serie >= 30) p.abzeichen.add('serie30');
    if (p.serie >= 100) p.abzeichen.add('serie100');
  }

  // ── Rangliste ────────────────────────────────────────────────────

  List<Profil> rangliste({required bool monat}) =>
      profile.values.toList()..sort(
        (a, b) => monat
            ? b.monatsPunkte.compareTo(a.monatsPunkte)
            : b.gesamtPunkte.compareTo(a.gesamtPunkte),
      );
}

/// Kurzform, damit `daten.dart` nicht von der UI-Übersetzung abhängt:
/// Fehlertexte werden in der UI mit `tr()` übersetzt.
String tr0(String s) => s;
