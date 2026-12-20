import 'dart:convert';

import '../i18n/sprache.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/ortsnamen.dart';
import '../design.dart';

import '../models/bundesland.dart';
import '../models/fang.dart';

/// Speichert alle Daten lokal auf dem Handy.
class Speicher extends ChangeNotifier {
  Speicher(this._prefs) {
    _laden();
  }

  static Future<Speicher> oeffnen() async =>
      Speicher(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  final List<Fang> faenge = [];
  final List<Spot> spots = [];
  Bundesland bundesland = Bundesland.ooe;

  /// Urlaubsmodus: bis zu diesem Tag gelten die Regeln von [bundesland],
  /// danach wieder die des Heimat-Bundeslands ([heimatLand]).
  DateTime? urlaubBis;
  Bundesland heimatLand = Bundesland.ooe;
  bool get imUrlaub => urlaubBis != null;
  int besteQuizPunkte = 0;

  /// Prüfungsmodus schon einmal bestanden (Angel-Karriere).
  bool pruefungBestanden = false;

  /// Zuletzt gesehenes Karriere-Level (für „Level-up!“).
  int karriereGesehen = 1;

  /// Filter im Gewässer-Tab ('' = alle).
  String bezirk = 'Braunau';
  String gemeinde = '';

  /// Selbst gewählter Heimatort (kein GPS): "Land|Bezirk|Gemeinde".
  String heimat = '';
  double? heimatLat;
  double? heimatLon;

  /// Einfachere Texte und Erklärungen für Kinder und Anfänger.
  bool jungangler = false;

  /// Fische für den Schonzeit-Countdown.
  List<String> lieblingsfische = const ['hecht', 'zander', 'bachforelle',
    'karpfen'];

  /// Gewässer, denen ich folge (IDs), in der Reihenfolge des Hinzufügens.
  List<String> favoriten = const [];

  bool istFavorit(String id) => favoriten.contains(id);

  /// Einführung beim ersten Start schon gezeigt?
  bool einfuehrungGesehen = false;

  /// Hat der Nutzer zugestimmt, dass Fotos und Fragen an Austro AI gehen?
  bool kiEinwilligung = false;

  /// Digitale Fischerkarte (nur zur Übersicht, ersetzt nicht die amtliche).
  Map<String, String> fischerkarte = const {};

  /// Aussehen: Design und hell/dunkel (unabhängig voneinander).
  AppDesign design = AppDesign.klassisch;
  Darstellung darstellung = Darstellung.system;
  Sprache sprache = Sprache.system;

  /// Zuletzt weggeklicktes Fern-Banner (dessen ID).
  String bannerWeg = '';

  /// Bis zu welchem Stand „Was ist neu?“ gezeigt wurde.
  int wasIstNeuGesehen = 0;

  /// Bis wann die Neuigkeiten (Glocke) gelesen sind.
  DateTime neuigkeitenGesehen = DateTime.fromMillisecondsSinceEpoch(0);

  /// Erledigte Wochen-Challenges, z. B. "2026-40".
  List<String> erledigteChallenges = const [];

  /// Beißindex-Push: melden, wenn der Beißindex morgen top ist (ab 1.2).
  bool beissPush = true;

  /// Wann Zielfisch bzw. der CSV-Export benutzt wurde (für die
  /// Gratis-Grenzen in `nutzungs_limit.dart`).
  List<DateTime> zielfischNutzungen = const [];
  List<DateTime> csvExporte = const [];

  String get heimatName => heimat.isEmpty ? '' : heimat.split('|').last;

  void _laden() {
    faenge.addAll(_liste('faenge').map(Fang.fromJson));
    faenge.sort((a, b) => b.datum.compareTo(a.datum));
    spots.addAll(_liste('spots').map(Spot.fromJson));
    bundesland =
        Bundesland.ausName(_prefs.getString('bundesland')) ?? Bundesland.ooe;
    heimatLand = bundesland;
    final ub = _prefs.getInt('urlaubBis');
    final ul = Bundesland.ausName(_prefs.getString('urlaubLand'));
    if (ub != null && ul != null) {
      final bis = DateTime.fromMillisecondsSinceEpoch(ub);
      if (DateTime.now().isBefore(bis.add(const Duration(days: 1)))) {
        urlaubBis = bis;
        bundesland = ul;
      } else {
        _prefs.remove('urlaubBis');
        _prefs.remove('urlaubLand');
      }
    }
    besteQuizPunkte = _prefs.getInt('besteQuizPunkte') ?? 0;
    pruefungBestanden = _prefs.getBool('pruefungBestanden') ?? false;
    karriereGesehen = _prefs.getInt('karriereGesehen') ?? 1;
    bezirk = _prefs.getString('bezirk') ??
        (bundesland == Bundesland.ooe ? 'Braunau' : '');
    gemeinde = _prefs.getString('gemeinde') ?? '';
    heimat = _prefs.getString('heimat') ?? '';
    heimatLat = _prefs.getDouble('heimatLat');
    heimatLon = _prefs.getDouble('heimatLon');
    jungangler = _prefs.getBool('jungangler') ?? false;
    einfuehrungGesehen = _prefs.getBool('einfuehrung') ?? false;
    kiEinwilligung = _prefs.getBool('kiEinwilligung') ?? false;
    // Neue Installationen starten im neuen Design, bisherige Nutzer behalten
    // ihr gewohntes, bis sie selbst umschalten.
    design = AppDesign.values.asNameMap()[_prefs.getString('design')] ??
        (einfuehrungGesehen ? AppDesign.klassisch : AppDesign.neu);
    final karte = _prefs.getString('fischerkarte');
    if (karte != null) {
      try {
        fischerkarte = Map<String, String>.from(jsonDecode(karte) as Map);
      } catch (_) {}
    }
    sprache = Sprache.values.asNameMap()[_prefs.getString('sprache')] ??
        Sprache.system;
    darstellung =
        Darstellung.values.asNameMap()[_prefs.getString('darstellung')] ??
            Darstellung.system;
    wasIstNeuGesehen = _prefs.getInt('wasIstNeu') ?? 0;
    ortsnamenArt =
        OrtsnamenArt.values.asNameMap()[_prefs.getString('ortsnamen')] ??
            OrtsnamenArt.deutsch;
    bannerWeg = _prefs.getString('bannerWeg') ?? '';
    neuigkeitenGesehen = DateTime.fromMillisecondsSinceEpoch(
        _prefs.getInt('neuigkeitenGesehen') ?? 0);
    favoriten = _prefs.getStringList('favoriten') ?? const [];
    lieblingsfische =
        _prefs.getStringList('lieblingsfische') ?? lieblingsfische;
    erledigteChallenges = _prefs.getStringList('challenges') ?? const [];
    beissPush = _prefs.getBool('beissPush') ?? true;
    zielfischNutzungen = _zeiten('zielfischNutzungen');
    csvExporte = _zeiten('csvExporte');
  }

  List<DateTime> _zeiten(String key) => [
        for (final t in _prefs.getStringList(key) ?? const <String>[])
          if (int.tryParse(t) case final ms?)
            DateTime.fromMillisecondsSinceEpoch(ms),
      ];

  /// Hängt [jetzt] an und behält nur die letzten 40 Tage.
  Future<List<DateTime>> _zeitMerken(
      String key, List<DateTime> alt, DateTime jetzt) async {
    final grenze = jetzt.subtract(const Duration(days: 40));
    final neu = [...alt.where((d) => d.isAfter(grenze)), jetzt];
    await _prefs.setStringList(
        key, [for (final d in neu) '${d.millisecondsSinceEpoch}']);
    return neu;
  }

  /// Gespeicherte Nutzungen unter [key] (z. B. 'kiFotoNutzungen').
  List<DateTime> nutzungen(String key) => _zeiten(key);

  /// Merkt eine Nutzung unter [key] (für Gratis-Grenzen).
  Future<void> nutzungMerken(String key, [DateTime? jetzt]) =>
      _zeitMerken(key, _zeiten(key), jetzt ?? DateTime.now());

  Future<void> zielfischGenutzt([DateTime? jetzt]) async {
    zielfischNutzungen = await _zeitMerken(
        'zielfischNutzungen', zielfischNutzungen, jetzt ?? DateTime.now());
  }

  Future<void> csvExportiert([DateTime? jetzt]) async {
    csvExporte =
        await _zeitMerken('csvExporte', csvExporte, jetzt ?? DateTime.now());
  }

  Future<void> beissPushSetzen(bool an) async {
    beissPush = an;
    notifyListeners();
    await _prefs.setBool('beissPush', an);
  }

  Future<void> heimatSetzen(String wert, double lat, double lon) async {
    heimat = wert;
    heimatLat = lat;
    heimatLon = lon;
    notifyListeners();
    await _prefs.setString('heimat', wert);
    await _prefs.setDouble('heimatLat', lat);
    await _prefs.setDouble('heimatLon', lon);
  }

  Future<void> heimatLoeschen() async {
    heimat = '';
    heimatLat = null;
    heimatLon = null;
    notifyListeners();
    await _prefs.remove('heimat');
    await _prefs.remove('heimatLat');
    await _prefs.remove('heimatLon');
  }

  Future<void> favoritUmschalten(String id) async {
    final neu = [...favoriten];
    neu.contains(id) ? neu.remove(id) : neu.add(id);
    favoriten = neu;
    notifyListeners();
    await _prefs.setStringList('favoriten', neu);
  }

  Future<void> neuigkeitenGelesen() async {
    neuigkeitenGesehen = DateTime.now();
    notifyListeners();
    await _prefs.setInt(
        'neuigkeitenGesehen', neuigkeitenGesehen.millisecondsSinceEpoch);
  }

  Future<void> bannerAusblenden(String id) async {
    bannerWeg = id;
    notifyListeners();
    await _prefs.setString('bannerWeg', id);
  }

  Future<void> wasIstNeuErledigt(int stand) async {
    wasIstNeuGesehen = stand;
    await _prefs.setInt('wasIstNeu', stand);
  }

  Future<void> fischerkarteSetzen(Map<String, String> karte) async {
    fischerkarte = karte;
    notifyListeners();
    await _prefs.setString('fischerkarte', jsonEncode(karte));
  }

  Future<void> designSetzen(AppDesign d) async {
    design = d;
    notifyListeners();
    await _prefs.setString('design', d.name);
  }

  Future<void> spracheSetzen(Sprache s) async {
    sprache = s;
    notifyListeners();
    await _prefs.setString('sprache', s.name);
  }

  /// Ortsnamen in Südtirol (ab 1.3): Deutsch, Italienisch oder beides.
  OrtsnamenArt get ortsnamen => ortsnamenArt;

  Future<void> ortsnamenSetzen(OrtsnamenArt a) async {
    ortsnamenArt = a;
    notifyListeners();
    await _prefs.setString('ortsnamen', a.name);
  }

  Future<void> darstellungSetzen(Darstellung d) async {
    darstellung = d;
    notifyListeners();
    await _prefs.setString('darstellung', d.name);
  }

  Future<void> kiEinwilligen() async {
    kiEinwilligung = true;
    notifyListeners();
    await _prefs.setBool('kiEinwilligung', true);
  }

  Future<void> einfuehrungErledigt() async {
    einfuehrungGesehen = true;
    notifyListeners();
    await _prefs.setBool('einfuehrung', true);
  }

  Future<void> junganglerSetzen(bool an) async {
    jungangler = an;
    notifyListeners();
    await _prefs.setBool('jungangler', an);
  }

  Future<void> lieblingsfischUmschalten(String id) async {
    final neu = [...lieblingsfische];
    neu.contains(id) ? neu.remove(id) : neu.add(id);
    lieblingsfische = neu;
    notifyListeners();
    await _prefs.setStringList('lieblingsfische', neu);
  }

  Future<void> challengeErledigt(String schluessel) async {
    if (erledigteChallenges.contains(schluessel)) return;
    erledigteChallenges = [...erledigteChallenges, schluessel];
    notifyListeners();
    await _prefs.setStringList('challenges', erledigteChallenges);
  }

  List<Map<String, dynamic>> _liste(String key) {
    final roh = _prefs.getString(key);
    if (roh == null) return [];
    return (jsonDecode(roh) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _speichern(String key, List<dynamic> items) => _prefs.setString(
        key,
        jsonEncode(items.map((e) => e.toJson()).toList()),
      );

  String neueId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> fangSpeichern(Fang fang) async {
    faenge.removeWhere((f) => f.id == fang.id);
    faenge.add(fang);
    faenge.sort((a, b) => b.datum.compareTo(a.datum));
    notifyListeners();
    await _speichern('faenge', faenge);
  }

  Future<void> fangLoeschen(String id) async {
    faenge.removeWhere((f) => f.id == id);
    notifyListeners();
    await _speichern('faenge', faenge);
  }

  /// Nach dem Hochladen ins Konto.
  Future<void> lokaleFaengeLeeren() async {
    faenge.clear();
    notifyListeners();
    await _prefs.remove('faenge');
  }

  Future<void> spotSpeichern(Spot spot) async {
    spots.add(spot);
    notifyListeners();
    await _speichern('spots', spots);
  }

  Future<void> spotLoeschen(String id) async {
    spots.removeWhere((s) => s.id == id);
    notifyListeners();
    await _speichern('spots', spots);
  }

  Future<void> urlaubStarten(Bundesland land, DateTime bis) async {
    urlaubBis = DateTime(bis.year, bis.month, bis.day);
    bundesland = land;
    notifyListeners();
    await _prefs.setString('urlaubLand', land.name);
    await _prefs.setInt('urlaubBis', urlaubBis!.millisecondsSinceEpoch);
  }

  Future<void> urlaubBeenden() async {
    urlaubBis = null;
    bundesland = heimatLand;
    notifyListeners();
    await _prefs.remove('urlaubLand');
    await _prefs.remove('urlaubBis');
  }

  Future<void> bundeslandSetzen(Bundesland land) async {
    if (imUrlaub) await urlaubBeenden();
    heimatLand = land;
    if (land != bundesland) {
      bezirk = '';
      gemeinde = '';
      await _prefs.setString('bezirk', '');
      await _prefs.setString('gemeinde', '');
    }
    bundesland = land;
    notifyListeners();
    await _prefs.setString('bundesland', land.name);
  }

  Future<void> ortSetzen({required String bezirk, String gemeinde = ''}) async {
    this.bezirk = bezirk;
    this.gemeinde = gemeinde;
    notifyListeners();
    await _prefs.setString('bezirk', bezirk);
    await _prefs.setString('gemeinde', gemeinde);
  }

  Future<void> pruefungBestandenSetzen() async {
    if (pruefungBestanden) return;
    pruefungBestanden = true;
    notifyListeners();
    await _prefs.setBool('pruefungBestanden', true);
  }

  Future<void> karriereGesehenSetzen(int level) async {
    if (level == karriereGesehen) return;
    karriereGesehen = level;
    notifyListeners();
    await _prefs.setInt('karriereGesehen', level);
  }

  Future<void> quizErgebnis(int punkte) async {
    if (punkte <= besteQuizPunkte) return;
    besteQuizPunkte = punkte;
    notifyListeners();
    await _prefs.setInt('besteQuizPunkte', punkte);
  }
}
