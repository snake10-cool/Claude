/// Datenmodelle von TwelveUp. Alles lässt sich als JSON speichern
/// (lokal im Demo-Modus, später in Firestore).
library;

import 'extra.dart';

export 'extra.dart';

enum Kategorie {
  spiel('Spiel'),
  werkzeug('Werkzeug'),
  lernen('Lernen'),
  sozial('Sozial'),
  gesundheit('Gesundheit'),
  finanzen('Finanzen'),
  sonstiges('Sonstiges');

  const Kategorie(this.titel);
  final String titel;
}

enum MeldeGrund {
  nichtAuffindbar('Nicht auffindbar'),
  absturz('Stürzt sofort ab'),
  linkKaputt('Play-Store-Link geht nicht'),
  unpassend('Unpassender Inhalt'),
  betrug('Fake oder Betrug');

  const MeldeGrund(this.titel);
  final String titel;
}

T _enum<T extends Enum>(List<T> werte, Object? name, T standard) {
  for (final w in werte) {
    if (w.name == name) return w;
  }
  return standard;
}

class Profil {
  Profil({
    required this.id,
    required this.name,
    this.farbe = 0,
    this.punkte = 0,
    this.vertrauen = 50,
    this.pro = false,
    this.nutzungszugriff = false,
    this.gesperrtBisTag,
    Set<String>? abzeichen,
    Set<String>? blockiert,
    this.getesteteApps = 0,
    this.durchgehalten = 0,
    this.abgesprungen = 0,
    this.absturzMeldungen = 0,
    this.serie = 0,
    this.monatsPunkte = 0,
    this.gesamtPunkte = 0,
  }) : abzeichen = abzeichen ?? {},
       blockiert = blockiert ?? {};

  final String id;
  String name;
  int farbe;
  int punkte;
  int vertrauen;
  bool pro;
  bool nutzungszugriff;
  int? gesperrtBisTag;
  final Set<String> abzeichen;
  final Set<String> blockiert;
  int getesteteApps;
  int durchgehalten;
  int abgesprungen;
  int absturzMeldungen;
  int serie;
  int monatsPunkte;
  int gesamtPunkte;

  // ── Profilseite (wie bei Discord) ──
  String bio = '';
  String status = '';
  Gestaltung gestaltung = Gestaltung();

  /// Im Punkte-Shop gekaufte Effekte und Rahmen.
  Set<String> gekauft = {};

  /// Spezialgebiete, z. B. Spiele, Tablet, Barrierefreiheit.
  Set<String> spezial = {};
  String geraet = '';
  int android = 0;

  /// Joker: verhindert einmal einen Strike.
  int joker = 0;
  bool mentor = false;
  String? eingeladenVon;
  bool einladungsBonusBezahlt = false;

  /// Woche → erledigte Challenge-IDs.
  Map<String, Set<String>> challenges = {};

  /// Zuverlässigkeit in Prozent: durchgehaltene Tests von allen beendeten.
  int get zuverlaessigkeit {
    final alle = durchgehalten + abgesprungen;
    if (alle == 0) return 100;
    return (durchgehalten * 100 / alle).round();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'farbe': farbe,
    'punkte': punkte,
    'vertrauen': vertrauen,
    'pro': pro,
    'nutzungszugriff': nutzungszugriff,
    'gesperrtBisTag': gesperrtBisTag,
    'abzeichen': abzeichen.toList(),
    'blockiert': blockiert.toList(),
    'getesteteApps': getesteteApps,
    'durchgehalten': durchgehalten,
    'abgesprungen': abgesprungen,
    'absturzMeldungen': absturzMeldungen,
    'serie': serie,
    'monatsPunkte': monatsPunkte,
    'gesamtPunkte': gesamtPunkte,
    'bio': bio,
    'status': status,
    'gestaltung': gestaltung.toJson(),
    'gekauft': gekauft.toList(),
    'spezial': spezial.toList(),
    'geraet': geraet,
    'android': android,
    'joker': joker,
    'mentor': mentor,
    'eingeladenVon': eingeladenVon,
    'einladungsBonusBezahlt': einladungsBonusBezahlt,
    'challenges': challenges.map((k, v) => MapEntry(k, v.toList())),
  };

  factory Profil.fromJson(Map<String, dynamic> j) =>
      Profil(
          id: j['id'] as String,
          name: j['name'] as String? ?? '',
          farbe: j['farbe'] as int? ?? 0,
          punkte: j['punkte'] as int? ?? 0,
          vertrauen: j['vertrauen'] as int? ?? 50,
          pro: j['pro'] as bool? ?? false,
          nutzungszugriff: j['nutzungszugriff'] as bool? ?? false,
          gesperrtBisTag: j['gesperrtBisTag'] as int?,
          abzeichen: {...?(j['abzeichen'] as List?)?.cast<String>()},
          blockiert: {...?(j['blockiert'] as List?)?.cast<String>()},
          getesteteApps: j['getesteteApps'] as int? ?? 0,
          durchgehalten: j['durchgehalten'] as int? ?? 0,
          abgesprungen: j['abgesprungen'] as int? ?? 0,
          absturzMeldungen: j['absturzMeldungen'] as int? ?? 0,
          serie: j['serie'] as int? ?? 0,
          monatsPunkte: j['monatsPunkte'] as int? ?? 0,
          gesamtPunkte: j['gesamtPunkte'] as int? ?? 0,
        )
        ..bio = j['bio'] as String? ?? ''
        ..status = j['status'] as String? ?? ''
        ..gestaltung = Gestaltung.fromJson(j['gestaltung'])
        ..gekauft = {...?(j['gekauft'] as List?)?.cast<String>()}
        ..spezial = {...?(j['spezial'] as List?)?.cast<String>()}
        ..geraet = j['geraet'] as String? ?? ''
        ..android = j['android'] as int? ?? 0
        ..joker = j['joker'] as int? ?? 0
        ..mentor = j['mentor'] as bool? ?? false
        ..eingeladenVon = j['eingeladenVon'] as String?
        ..einladungsBonusBezahlt = j['einladungsBonusBezahlt'] as bool? ?? false
        ..challenges = {
          for (final e in ((j['challenges'] as Map?) ?? {}).entries)
            e.key as String: {...(e.value as List).cast<String>()},
        };
}

class Meldung {
  Meldung({
    required this.vonId,
    required this.grund,
    required this.tag,
    this.text = '',
    this.erledigt = false,
  });

  final String vonId;
  final MeldeGrund grund;
  final int tag;
  final String text;
  bool erledigt;

  Map<String, dynamic> toJson() => {
    'vonId': vonId,
    'grund': grund.name,
    'tag': tag,
    'text': text,
    'erledigt': erledigt,
  };

  factory Meldung.fromJson(Map<String, dynamic> j) => Meldung(
    vonId: j['vonId'] as String,
    grund: _enum(MeldeGrund.values, j['grund'], MeldeGrund.nichtAuffindbar),
    tag: j['tag'] as int? ?? 0,
    text: j['text'] as String? ?? '',
    erledigt: j['erledigt'] as bool? ?? false,
  );
}

class Feedback {
  Feedback({required this.vonId, required this.text, required this.tag});

  final String vonId;
  final String text;
  final int tag;

  Map<String, dynamic> toJson() => {'vonId': vonId, 'text': text, 'tag': tag};

  factory Feedback.fromJson(Map<String, dynamic> j) => Feedback(
    vonId: j['vonId'] as String,
    text: j['text'] as String? ?? '',
    tag: j['tag'] as int? ?? 0,
  );
}

class Nachricht {
  Nachricht({
    required this.id,
    required this.vonId,
    required this.text,
    required this.zeit,
    Set<String>? meldungen,
  }) : meldungen = meldungen ?? {};

  final String id;
  final String vonId;
  final String text;
  final DateTime zeit;

  /// IDs der Leute, die diese Nachricht gemeldet haben.
  final Set<String> meldungen;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vonId': vonId,
    'text': text,
    'zeit': zeit.millisecondsSinceEpoch,
    'meldungen': meldungen.toList(),
  };

  factory Nachricht.fromJson(Map<String, dynamic> j) => Nachricht(
    id: j['id'] as String,
    vonId: j['vonId'] as String,
    text: j['text'] as String? ?? '',
    zeit: DateTime.fromMillisecondsSinceEpoch(j['zeit'] as int? ?? 0),
    meldungen: {...?(j['meldungen'] as List?)?.cast<String>()},
  );
}

/// Eine eingetragene App, die Tester sucht.
class AppEintrag {
  AppEintrag({
    required this.id,
    required this.besitzerId,
    required this.name,
    required this.paket,
    this.kategorie = Kategorie.sonstiges,
    this.sprache = 'en',
    this.bleibtInstalliert = false,
    this.beschreibung = '',
    this.wasTesten = '',
    this.schnellGuthaben = 0,
    this.sechzehnGuthaben = 0,
    this.inSchnell = false,
    this.inSechzehn = false,
    this.pausiert = false,
    this.pausen = 0,
    this.entfernt = false,
    this.produktionszugang = false,
    this.schnellTests = 0,
    required this.eingetragenTag,
    List<Meldung>? meldungen,
    List<Feedback>? feedback,
    Set<String>? sechzehnTester,
    Map<int, int>? verlauf,
    List<Nachricht>? chat,
  }) : meldungen = meldungen ?? [],
       feedback = feedback ?? [],
       sechzehnTester = sechzehnTester ?? {},
       verlauf = verlauf ?? {},
       chat = chat ?? [];

  final String id;
  final String besitzerId;
  String name;
  String paket;
  Kategorie kategorie;
  String sprache;
  bool bleibtInstalliert;
  String beschreibung;
  String wasTesten;
  int schnellGuthaben;
  int sechzehnGuthaben;
  bool inSchnell;
  bool inSechzehn;
  bool pausiert;
  int pausen;
  bool entfernt;
  bool produktionszugang;
  int schnellTests;
  final int eingetragenTag;
  final List<Meldung> meldungen;
  final List<Feedback> feedback;

  /// Tester, die sich in der 16-Tage-Liste fest eingetragen haben.
  final Set<String> sechzehnTester;

  /// Tag → aktive Tester an diesem Tag (für die Statistik).
  final Map<int, int> verlauf;
  final List<Nachricht> chat;

  // ── App-Seite und „Ausgeflogen“ ──
  Gestaltung gestaltung = Gestaltung();

  /// Sucht Beta-Tester (offener Test), bezahlt aus [betaGuthaben].
  bool betaAktiv = false;
  int betaGuthaben = 0;

  /// Sucht Tester für ein Update (interner Test).
  bool updateTestAktiv = false;
  String updateHinweis = '';

  /// Im Schaufenster bis einschließlich diesem Tag.
  int? schaufensterBisTag;
  List<BetaFeedback> betaFeedback = [];
  List<Bug> bugs = [];
  Umfrage? umfrage;

  /// Sprachen, in die übersetzt werden soll.
  Set<String> uebersetzungGesucht = {};
  List<Uebersetzung> uebersetzungen = [];
  String? mentorId;
  bool mentorBonusBezahlt = false;

  String get playLink => 'https://play.google.com/store/apps/details?id=$paket';

  int get offeneMeldungen => meldungen.where((m) => !m.erledigt).length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'besitzerId': besitzerId,
    'name': name,
    'paket': paket,
    'kategorie': kategorie.name,
    'sprache': sprache,
    'bleibtInstalliert': bleibtInstalliert,
    'beschreibung': beschreibung,
    'wasTesten': wasTesten,
    'schnellGuthaben': schnellGuthaben,
    'sechzehnGuthaben': sechzehnGuthaben,
    'inSchnell': inSchnell,
    'inSechzehn': inSechzehn,
    'pausiert': pausiert,
    'pausen': pausen,
    'entfernt': entfernt,
    'produktionszugang': produktionszugang,
    'schnellTests': schnellTests,
    'eingetragenTag': eingetragenTag,
    'meldungen': meldungen.map((m) => m.toJson()).toList(),
    'feedback': feedback.map((f) => f.toJson()).toList(),
    'sechzehnTester': sechzehnTester.toList(),
    'verlauf': verlauf.map((k, v) => MapEntry('$k', v)),
    'chat': chat.map((n) => n.toJson()).toList(),
    'gestaltung': gestaltung.toJson(),
    'betaAktiv': betaAktiv,
    'betaGuthaben': betaGuthaben,
    'updateTestAktiv': updateTestAktiv,
    'updateHinweis': updateHinweis,
    'schaufensterBisTag': schaufensterBisTag,
    'betaFeedback': betaFeedback.map((x) => x.toJson()).toList(),
    'bugs': bugs.map((x) => x.toJson()).toList(),
    'umfrage': umfrage?.toJson(),
    'uebersetzungGesucht': uebersetzungGesucht.toList(),
    'uebersetzungen': uebersetzungen.map((x) => x.toJson()).toList(),
    'mentorId': mentorId,
    'mentorBonusBezahlt': mentorBonusBezahlt,
  };

  factory AppEintrag.fromJson(Map<String, dynamic> j) =>
      AppEintrag(
          id: j['id'] as String,
          besitzerId: j['besitzerId'] as String,
          name: j['name'] as String? ?? '',
          paket: j['paket'] as String? ?? '',
          kategorie: _enum(
            Kategorie.values,
            j['kategorie'],
            Kategorie.sonstiges,
          ),
          sprache: j['sprache'] as String? ?? 'en',
          bleibtInstalliert: j['bleibtInstalliert'] as bool? ?? false,
          beschreibung: j['beschreibung'] as String? ?? '',
          wasTesten: j['wasTesten'] as String? ?? '',
          schnellGuthaben: j['schnellGuthaben'] as int? ?? 0,
          sechzehnGuthaben: j['sechzehnGuthaben'] as int? ?? 0,
          inSchnell: j['inSchnell'] as bool? ?? false,
          inSechzehn: j['inSechzehn'] as bool? ?? false,
          pausiert: j['pausiert'] as bool? ?? false,
          pausen: j['pausen'] as int? ?? 0,
          entfernt: j['entfernt'] as bool? ?? false,
          produktionszugang: j['produktionszugang'] as bool? ?? false,
          schnellTests: j['schnellTests'] as int? ?? 0,
          eingetragenTag: j['eingetragenTag'] as int? ?? 0,
          meldungen: [
            for (final m in (j['meldungen'] as List? ?? []))
              Meldung.fromJson((m as Map).cast<String, dynamic>()),
          ],
          feedback: [
            for (final f in (j['feedback'] as List? ?? []))
              Feedback.fromJson((f as Map).cast<String, dynamic>()),
          ],
          sechzehnTester: {...?(j['sechzehnTester'] as List?)?.cast<String>()},
          verlauf: {
            for (final e in ((j['verlauf'] as Map?) ?? {}).entries)
              int.parse(e.key as String): e.value as int,
          },
          chat: [
            for (final n in (j['chat'] as List? ?? []))
              Nachricht.fromJson((n as Map).cast<String, dynamic>()),
          ],
        )
        ..gestaltung = Gestaltung.fromJson(j['gestaltung'])
        ..betaAktiv = j['betaAktiv'] as bool? ?? false
        ..betaGuthaben = j['betaGuthaben'] as int? ?? 0
        ..updateTestAktiv = j['updateTestAktiv'] as bool? ?? false
        ..updateHinweis = j['updateHinweis'] as String? ?? ''
        ..schaufensterBisTag = j['schaufensterBisTag'] as int?
        ..betaFeedback = liste(j['betaFeedback'], BetaFeedback.fromJson)
        ..bugs = liste(j['bugs'], Bug.fromJson)
        ..umfrage = j['umfrage'] == null ? null : Umfrage.fromJson(j['umfrage'])
        ..uebersetzungGesucht = {
          ...?(j['uebersetzungGesucht'] as List?)?.cast<String>(),
        }
        ..uebersetzungen = liste(j['uebersetzungen'], Uebersetzung.fromJson)
        ..mentorId = j['mentorId'] as String?
        ..mentorBonusBezahlt = j['mentorBonusBezahlt'] as bool? ?? false;
}

/// Ein laufender Test: in einer Gruppe oder in der 16-Tage-Liste.
class Teilnahme {
  Teilnahme({
    required this.profilId,
    required this.startTag,
    this.appId,
    this.strikes = 0,
    this.perfekt = true,
    this.raus = false,
    this.fertig = false,
    Map<int, int>? getestetProTag,
  }) : getestetProTag = getestetProTag ?? {};

  final String profilId;

  /// In einer Gruppe: die eigene App des Mitglieds.
  /// In der 16-Tage-Liste: die getestete App.
  final String? appId;
  final int startTag;
  int strikes;
  bool perfekt;
  bool raus;
  bool fertig;

  /// Tag → Anzahl getesteter Apps (Gruppe) bzw. 1/0 (16-Tage-Liste).
  final Map<int, int> getestetProTag;

  Map<String, dynamic> toJson() => {
    'profilId': profilId,
    'appId': appId,
    'startTag': startTag,
    'strikes': strikes,
    'perfekt': perfekt,
    'raus': raus,
    'fertig': fertig,
    'getestetProTag': getestetProTag.map((k, v) => MapEntry('$k', v)),
  };

  factory Teilnahme.fromJson(Map<String, dynamic> j) => Teilnahme(
    profilId: j['profilId'] as String,
    appId: j['appId'] as String?,
    startTag: j['startTag'] as int? ?? 0,
    strikes: j['strikes'] as int? ?? 0,
    perfekt: j['perfekt'] as bool? ?? true,
    raus: j['raus'] as bool? ?? false,
    fertig: j['fertig'] as bool? ?? false,
    getestetProTag: {
      for (final e in ((j['getestetProTag'] as Map?) ?? {}).entries)
        int.parse(e.key as String): e.value as int,
    },
  );
}

enum GruppenPhase { sammeln, aktiv, fertig, abgebrochen }

class Gruppe {
  Gruppe({
    required this.id,
    required this.name,
    this.eigene = false,
    this.serie,
    this.nummer = 1,
    this.erstellerId,
    this.phase = GruppenPhase.sammeln,
    this.startTag,
    List<Teilnahme>? mitglieder,
    List<Nachricht>? chat,
  }) : mitglieder = mitglieder ?? [],
       chat = chat ?? [];

  final String id;
  String name;
  final bool eigene;

  /// Namensreihe, z. B. „Night Owls“. Ist eine Gruppe durch, öffnet
  /// die nächste mit derselben Reihe und der nächsten römischen Zahl.
  final String? serie;
  final int nummer;
  final String? erstellerId;
  GruppenPhase phase;
  int? startTag;
  final List<Teilnahme> mitglieder;
  final List<Nachricht> chat;

  Iterable<Teilnahme> get aktive => mitglieder.where((m) => !m.raus);

  Teilnahme? mitglied(String profilId) {
    for (final m in mitglieder) {
      if (m.profilId == profilId) return m;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'eigene': eigene,
    'serie': serie,
    'nummer': nummer,
    'erstellerId': erstellerId,
    'phase': phase.name,
    'startTag': startTag,
    'mitglieder': mitglieder.map((m) => m.toJson()).toList(),
    'chat': chat.map((n) => n.toJson()).toList(),
  };

  factory Gruppe.fromJson(Map<String, dynamic> j) => Gruppe(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    eigene: j['eigene'] as bool? ?? false,
    serie: j['serie'] as String?,
    nummer: j['nummer'] as int? ?? 1,
    erstellerId: j['erstellerId'] as String?,
    phase: _enum(GruppenPhase.values, j['phase'], GruppenPhase.sammeln),
    startTag: j['startTag'] as int?,
    mitglieder: [
      for (final m in (j['mitglieder'] as List? ?? []))
        Teilnahme.fromJson((m as Map).cast<String, dynamic>()),
    ],
    chat: [
      for (final n in (j['chat'] as List? ?? []))
        Nachricht.fromJson((n as Map).cast<String, dynamic>()),
    ],
  );
}

/// Eine Punkte-Buchung. Die Liste dient der Statistik und dem Anti-Cheat.
class Buchung {
  Buchung({
    required this.profilId,
    required this.betrag,
    required this.grund,
    required this.tag,
    this.verdaechtig = false,
  });

  final String profilId;
  final int betrag;
  final String grund;
  final int tag;
  bool verdaechtig;

  Map<String, dynamic> toJson() => {
    'profilId': profilId,
    'betrag': betrag,
    'grund': grund,
    'tag': tag,
    'verdaechtig': verdaechtig,
  };

  factory Buchung.fromJson(Map<String, dynamic> j) => Buchung(
    profilId: j['profilId'] as String,
    betrag: j['betrag'] as int? ?? 0,
    grund: j['grund'] as String? ?? '',
    tag: j['tag'] as int? ?? 0,
    verdaechtig: j['verdaechtig'] as bool? ?? false,
  );
}

/// 1 → I, 4 → IV, 12 → XII.
String roemisch(int n) {
  const werte = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1];
  const zeichen = [
    'M',
    'CM',
    'D',
    'CD',
    'C',
    'XC',
    'L',
    'XL',
    'X',
    'IX',
    'V',
    'IV',
    'I',
  ];
  final b = StringBuffer();
  for (var i = 0; i < werte.length; i++) {
    while (n >= werte[i]) {
      b.write(zeichen[i]);
      n -= werte[i];
    }
  }
  return b.toString();
}
