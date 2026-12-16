import 'dart:math';

import '../konfig/werte.dart';

/// Reine Rechenregeln ohne Speicher – leicht zu testen.
class Regeln {
  Regeln._();

  /// Preis nach Vertrauenslevel: hoch = Rabatt, niedrig = Aufschlag.
  static int kosten(int basis, int vertrauen) {
    if (vertrauen >= Werte.vertrauenHoch) {
      return (basis * (1 - Werte.rabattHoch)).round();
    }
    if (vertrauen < Werte.vertrauenNiedrig) {
      return (basis * (1 + Werte.aufschlagNiedrig)).round();
    }
    return basis;
  }

  static int vertrauenAendern(int alt, int delta) =>
      (alt + delta).clamp(0, 100);

  /// Wie viele der anderen Apps man pro Tag mindestens testen muss.
  static int mindestApps(int andere) =>
      (andere * Werte.gruppeMindestAnteil).ceil();

  /// Wertet einen Tag in einer Gruppe aus.
  static TagesErgebnis gruppenTag({
    required int getestet,
    required int andere,
    required int strikesBisher,
  }) {
    if (getestet >= mindestApps(andere)) {
      return TagesErgebnis(
        punkte: getestet * Werte.gruppePunkteProApp,
        strikes: strikesBisher,
        perfekt: getestet >= andere,
      );
    }
    return strike(strikesBisher);
  }

  /// Wertet einen Tag in der 16-Tage-Liste aus (eine App).
  static TagesErgebnis sechzehnTag({
    required bool getestet,
    required int strikesBisher,
  }) {
    if (getestet) {
      return TagesErgebnis(
        punkte: Werte.sechzehnPunkteProTag,
        strikes: strikesBisher,
        perfekt: true,
      );
    }
    return strike(strikesBisher);
  }

  /// 1. Strike: 0 Punkte. 2.: Minuspunkte. 3.: Rauswurf.
  static TagesErgebnis strike(int strikesBisher) {
    final s = strikesBisher + 1;
    if (s == 1) return TagesErgebnis(punkte: 0, strikes: s, perfekt: false);
    if (s == 2) {
      return TagesErgebnis(
        punkte: -Werte.strikeZweiMinus,
        strikes: s,
        perfekt: false,
      );
    }
    return TagesErgebnis(
      punkte: -Werte.strikeDreiMinus,
      strikes: s,
      perfekt: false,
      raus: true,
      vertrauen: Werte.strikeDreiVertrauen,
    );
  }

  /// Bonus am Ende einer Gruppe.
  static int gruppenBonus({required bool perfekt}) =>
      Werte.gruppeBonusDurchhalten + (perfekt ? Werte.gruppeBonusPerfekt : 0);

  /// Bonus am Ende eines 16-Tage-Tests.
  static int sechzehnBonus({required bool perfekt}) =>
      Werte.sechzehnBonusDurchhalten +
      (perfekt ? Werte.sechzehnBonusPerfekt : 0);

  /// Random-Knopf: Wenige Tester zählen am meisten. Pro-Apps zählen so,
  /// als hätten sie [Werte.proVorsprungTester] weniger. Jede n-te
  /// Zuteilung geht fest an eine Pro-App, damit Pro nie untergeht.
  static T? zuteilen<T>(
    List<T> kandidaten, {
    required int Function(T) tester,
    required bool Function(T) pro,
    required int zaehler,
    Random? zufall,
  }) {
    if (kandidaten.isEmpty) return null;
    final z = zufall ?? Random();
    final proListe = kandidaten.where(pro).toList();
    var auswahl = kandidaten;
    if (proListe.isNotEmpty && zaehler % Werte.proJedeNteZuteilung == 0) {
      auswahl = proListe;
    }
    int wert(T a) => tester(a) - (pro(a) ? Werte.proVorsprungTester : 0);
    final minimum = auswahl.map(wert).reduce(min);
    final beste = auswahl.where((a) => wert(a) == minimum).toList();
    return beste[z.nextInt(beste.length)];
  }

  /// Anti-Cheat: Mehr Punkte an einem Tag als möglich wirkt verdächtig.
  static bool verdaechtigeTagessumme(int summe) => summe > Werte.verdachtProTag;

  /// Bot-Erkennung in TwelveUp selbst: viele Klicks mit fast exakt
  /// gleichem Abstand schafft kein Mensch.
  static bool wirktWieBot(List<int> abstaendeMs) {
    if (abstaendeMs.length < Werte.botKlicksInFolge) return false;
    final letzte = abstaendeMs.sublist(
      abstaendeMs.length - Werte.botKlicksInFolge,
    );
    final schnitt = letzte.reduce((a, b) => a + b) / letzte.length;
    return letzte.every(
      (a) => (a - schnitt).abs() <= Werte.botAbstandToleranzMs,
    );
  }
}

class TagesErgebnis {
  const TagesErgebnis({
    required this.punkte,
    required this.strikes,
    required this.perfekt,
    this.raus = false,
    this.vertrauen = 0,
  });

  final int punkte;
  final int strikes;
  final bool perfekt;
  final bool raus;
  final int vertrauen;
}
