/// Zusätzliche Modelle: Gestaltung von Profil- und App-Seiten,
/// Beta-Feedback, Bug-Board, Umfragen, Übersetzungen, Ablehnungs-Wiki.
library;

Map<String, dynamic> _m(Object? o) => (o as Map).cast<String, dynamic>();

/// Aussehen einer Profil- oder App-Seite (ähnlich wie bei Discord).
class Gestaltung {
  Gestaltung({
    this.banner = 0,
    this.hintergrund = 'keiner',
    this.akzent,
    this.rahmen = 'keiner',
  });

  /// Index in [bannerVerlaeufe].
  int banner;

  /// Animierter Hintergrund, siehe `widgets/effekte.dart`.
  String hintergrund;

  /// Eigene Akzentfarbe als ARGB-Wert (null = Standard).
  int? akzent;

  /// Avatar-Rahmen.
  String rahmen;

  Map<String, dynamic> toJson() => {
    'banner': banner,
    'hintergrund': hintergrund,
    'akzent': akzent,
    'rahmen': rahmen,
  };

  factory Gestaltung.fromJson(Object? j) {
    if (j is! Map) return Gestaltung();
    final m = _m(j);
    return Gestaltung(
      banner: m['banner'] as int? ?? 0,
      hintergrund: m['hintergrund'] as String? ?? 'keiner',
      akzent: m['akzent'] as int?,
      rahmen: m['rahmen'] as String? ?? 'keiner',
    );
  }
}

enum PruefStatus { offen, bestaetigt, abgelehnt }

T _enum<T extends Enum>(List<T> werte, Object? name, T standard) {
  for (final w in werte) {
    if (w.name == name) return w;
  }
  return standard;
}

/// Feedback zu einer App im Beta- oder Update-Test. Punkte gibt es erst,
/// wenn der Entwickler es bestätigt.
class BetaFeedback {
  BetaFeedback({
    required this.id,
    required this.vonId,
    required this.text,
    required this.tag,
    this.update = false,
    this.status = PruefStatus.offen,
  });

  final String id;
  final String vonId;
  final String text;
  final int tag;

  /// true = Update-Test (interner Test), false = Beta-Test.
  final bool update;
  PruefStatus status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vonId': vonId,
    'text': text,
    'tag': tag,
    'update': update,
    'status': status.name,
  };

  factory BetaFeedback.fromJson(Object? j) {
    final m = _m(j);
    return BetaFeedback(
      id: m['id'] as String,
      vonId: m['vonId'] as String,
      text: m['text'] as String? ?? '',
      tag: m['tag'] as int? ?? 0,
      update: m['update'] as bool? ?? false,
      status: _enum(PruefStatus.values, m['status'], PruefStatus.offen),
    );
  }
}

/// Eintrag im Bug-Board einer App.
class Bug {
  Bug({
    required this.id,
    required this.vonId,
    required this.text,
    required this.tag,
    this.bild,
    this.status = PruefStatus.offen,
    this.behoben = false,
  });

  final String id;
  final String vonId;
  final String text;
  final int tag;

  /// Pfad zu einem Screenshot (im Demo-Modus nur am eigenen Handy).
  final String? bild;

  /// bestätigt = echter Bug (Punkte für den Tester).
  PruefStatus status;
  bool behoben;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vonId': vonId,
    'text': text,
    'tag': tag,
    'bild': bild,
    'status': status.name,
    'behoben': behoben,
  };

  factory Bug.fromJson(Object? j) {
    final m = _m(j);
    return Bug(
      id: m['id'] as String,
      vonId: m['vonId'] as String,
      text: m['text'] as String? ?? '',
      tag: m['tag'] as int? ?? 0,
      bild: m['bild'] as String?,
      status: _enum(PruefStatus.values, m['status'], PruefStatus.offen),
      behoben: m['behoben'] as bool? ?? false,
    );
  }
}

/// A/B-Abstimmung über den Store-Eintrag (Icon, Screenshot, Name …).
class Umfrage {
  Umfrage({
    required this.frage,
    required this.a,
    required this.b,
    this.bildA,
    this.bildB,
    Set<String>? stimmenA,
    Set<String>? stimmenB,
  }) : stimmenA = stimmenA ?? {},
       stimmenB = stimmenB ?? {};

  final String frage;
  final String a;
  final String b;
  final String? bildA;
  final String? bildB;
  final Set<String> stimmenA;
  final Set<String> stimmenB;

  bool hatAbgestimmt(String id) =>
      stimmenA.contains(id) || stimmenB.contains(id);

  Map<String, dynamic> toJson() => {
    'frage': frage,
    'a': a,
    'b': b,
    'bildA': bildA,
    'bildB': bildB,
    'stimmenA': stimmenA.toList(),
    'stimmenB': stimmenB.toList(),
  };

  factory Umfrage.fromJson(Object? j) {
    final m = _m(j);
    return Umfrage(
      frage: m['frage'] as String? ?? '',
      a: m['a'] as String? ?? '',
      b: m['b'] as String? ?? '',
      bildA: m['bildA'] as String?,
      bildB: m['bildB'] as String?,
      stimmenA: {...?(m['stimmenA'] as List?)?.cast<String>()},
      stimmenB: {...?(m['stimmenB'] as List?)?.cast<String>()},
    );
  }
}

/// Übersetzung der Store-Beschreibung durch einen Muttersprachler.
class Uebersetzung {
  Uebersetzung({
    required this.id,
    required this.vonId,
    required this.sprache,
    required this.text,
    this.status = PruefStatus.offen,
  });

  final String id;
  final String vonId;
  final String sprache;
  final String text;
  PruefStatus status;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vonId': vonId,
    'sprache': sprache,
    'text': text,
    'status': status.name,
  };

  factory Uebersetzung.fromJson(Object? j) {
    final m = _m(j);
    return Uebersetzung(
      id: m['id'] as String,
      vonId: m['vonId'] as String,
      sprache: m['sprache'] as String? ?? '',
      text: m['text'] as String? ?? '',
      status: _enum(PruefStatus.values, m['status'], PruefStatus.offen),
    );
  }
}

/// Ablehnungs-Wiki: Warum Google einen Antrag abgelehnt hat und was half.
class WikiEintrag {
  WikiEintrag({
    required this.id,
    required this.vonId,
    required this.grund,
    required this.loesung,
    required this.tag,
    Set<String>? hilfreich,
  }) : hilfreich = hilfreich ?? {};

  final String id;
  final String vonId;
  final String grund;
  final String loesung;
  final int tag;
  final Set<String> hilfreich;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vonId': vonId,
    'grund': grund,
    'loesung': loesung,
    'tag': tag,
    'hilfreich': hilfreich.toList(),
  };

  factory WikiEintrag.fromJson(Object? j) {
    final m = _m(j);
    return WikiEintrag(
      id: m['id'] as String,
      vonId: m['vonId'] as String,
      grund: m['grund'] as String? ?? '',
      loesung: m['loesung'] as String? ?? '',
      tag: m['tag'] as int? ?? 0,
      hilfreich: {...?(m['hilfreich'] as List?)?.cast<String>()},
    );
  }
}

List<T> liste<T>(Object? j, T Function(Object?) f) => [
  for (final x in (j as List? ?? [])) f(x),
];
