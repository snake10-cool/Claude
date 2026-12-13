import '../models/bundesland.dart';
import '../models/fisch.dart';

/// Schonzeiten und Mindestmaße in den Nachbarregionen (ab 1.1).
///
/// Bayern: Anlage zu § 11 AVBayFiG, gültig ab 01.06.2025 (gesetze-bayern.de).
///   Gebiete: D = Donau, E = Elbe, R = Rhein, W = Weser. Die
///   Bezirksfischereiverordnungen und der Erlaubnisschein können strenger
///   sein, z. B. Mittelfranken: Bachforelle 28 cm in Fließgewässern.
/// Südtirol: Landesgesetz Fischerei Nr. 28/1978 und Durchführungsverordnung.
///   Die Werte sind noch nicht aus dem amtlichen Text geprüft und daher als
///   „bitte prüfen“ markiert.
/// Trentino: Legge provinciale 60/1978 und Calendario ittico. Noch keine
///   geprüften Werte, deshalb „unbekannt“ (die App zeigt „bitte prüfen“).
///
/// Tschechien (ab 1.3): Vyhláška 197/2004 Sb. (Mindestmaße, Schonzeiten in
///   Nicht-Salmonidenrevieren). Aus dem Gedächtnis, nicht amtlich geprüft –
///   deshalb „bitte prüfen“. Die Revierordnung (ČRS/MRS) kann abweichen.
/// Slowenien, Kroatien (ab 1.3): noch keine geprüften Werte – die App zeigt
///   „unbekannt – bitte prüfen“. Regeln stehen auf der Tageskarte.
///
/// Werte ohne amtliche Prüfung haben immer einen Hinweis. Korrekturen gehen
/// ohne Update über die Fern-Konfig (`regelKorrekturen`).
const _by = Bundesland.bayern;
const _bz = Bundesland.suedtirol;

const _cz = Bundesland.tschechien;
const _czPruefen = 'Noch nicht amtlich geprüft (Vyhláška 197/2004) – '
    'Revierordnung auf der Povolenka beachten.';

const _bayernQuelle = 'AVBayFiG Anlage (ab 1.6.2025). Erlaubnisschein und '
    'Bezirksverordnung können strenger sein.';
const _bzPruefen = 'Noch nicht amtlich geprüft – Fischereikarte/Revier '
    'beachten (Amt für Jagd und Fischerei, Bozen).';

const regelnAusland = <String, Map<Bundesland, Regel>>{
  'bachforelle': {
    _by: Regel(von: Tag(1, 10), bis: Tag(15, 3), mindestmassCm: 26,
        hinweis: _bayernQuelle),
    _bz: Regel(von: Tag(1, 12), bis: Tag(10, 2), mindestmassCm: 25,
        hinweis: 'Schonzeit bis zum 2. Samstag im Februar. $_bzPruefen'),
  },
  'regenbogenforelle': {
    _cz: Regel(mindestmassCm: 25, hinweis: _czPruefen),
    _by: Regel(von: Tag(15, 12), bis: Tag(15, 3), mindestmassCm: 26,
        hinweis: _bayernQuelle),
  },
  'seeforelle': {
    _by: Regel(von: Tag(1, 10), bis: Tag(15, 3), mindestmassCm: 60,
        hinweis: 'Gilt im Donau- und Rheingebiet. $_bayernQuelle'),
  },
  'aesche': {
    _by: Regel(von: Tag(1, 1), bis: Tag(30, 4), mindestmassCm: 35,
        hinweis: _bayernQuelle),
    _bz: Regel(von: Tag(1, 1), bis: Tag(31, 5), mindestmassCm: 33,
        hinweis: _bzPruefen),
  },
  'huchen': {
    _by: Regel(von: Tag(15, 2), bis: Tag(30, 6), mindestmassCm: 90,
        hinweis: 'Nur im Donaugebiet. $_bayernQuelle'),
  },
  'hecht': {
    _by: Regel(von: Tag(15, 2), bis: Tag(30, 4), mindestmassCm: 50,
        hinweis: _bayernQuelle),
    _cz: Regel(von: Tag(1, 1), bis: Tag(15, 6), mindestmassCm: 50,
        hinweis: _czPruefen),
    _bz: Regel(von: Tag(15, 2), bis: Tag(5, 4), mindestmassCm: 45,
        hinweis: 'Schonzeit bis zum 1. Samstag im April. $_bzPruefen'),
  },
  'zander': {
    _by: Regel(von: Tag(15, 2), bis: Tag(30, 4), mindestmassCm: 50,
        hinweis: _bayernQuelle),
    _cz: Regel(von: Tag(1, 1), bis: Tag(15, 6), mindestmassCm: 45,
        hinweis: _czPruefen),
  },
  'karpfen': {
    _by: Regel(mindestmassCm: 35, hinweis: _bayernQuelle),
    _cz: Regel(mindestmassCm: 40, hinweis: _czPruefen),
  },
  'wels': {
    _cz: Regel(von: Tag(1, 1), bis: Tag(15, 6), mindestmassCm: 70,
        hinweis: _czPruefen),
  },
  'schleie': {
    _by: Regel(von: Tag(1, 5), bis: Tag(30, 6), mindestmassCm: 26,
        hinweis: _bayernQuelle),
  },
  'aal': {
    _by: Regel(von: Tag(1, 10), bis: Tag(31, 12), mindestmassCm: 50,
        hinweis: 'Schonzeit nur im Elbe-, Rhein- und Wesergebiet. '
            '$_bayernQuelle'),
  },
  'marmorierte_forelle': {
    _bz: Regel.ganzjaehrig(),
    Bundesland.trentino: Regel.ganzjaehrig(),
  },
};
