import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'modelle.dart';
import 'quellen.dart';

/// Hält alle Einträge. Zeigt sofort Grundliste und zuletzt geladene Termine
/// und fragt dann die Live-Quellen ab.
class Speicher extends ChangeNotifier {
  Speicher({http.Client? client, this.ordner, DateTime Function()? jetzt})
      : _client = client ?? http.Client(),
        jetzt = jetzt ?? DateTime.now;

  static const _eingebaut = String.fromEnvironment('TICKETMASTER_KEY');
  static const _alleWie = Duration(hours: 6);

  final http.Client _client;
  final DateTime Function() jetzt;

  /// Ordner für die gespeicherten Antworten (in Tests vorgegeben).
  Directory? ordner;

  late SharedPreferences _prefs;
  List<Eintrag> _grund = const [];
  final Map<String, List<Eintrag>> _teile = {};

  List<Eintrag> alle = const [];
  Set<String> gemerkt = {};
  bool laedt = false;
  DateTime? stand;

  /// Quellen, die beim letzten Laden nicht erreichbar waren.
  Set<String> fehler = {};

  DateTime get heute => nurTag(jetzt());
  String get eigenerSchluessel => _prefs.getString('tm_key') ?? '';
  String get _schluessel => eigenerSchluessel.isNotEmpty ? eigenerSchluessel : _eingebaut;
  bool get ticketmasterAktiv => _schluessel.isNotEmpty;

  Future<void> starten() async {
    _prefs = await SharedPreferences.getInstance();
    gemerkt = (_prefs.getStringList('gemerkt') ?? []).toSet();
    final ms = _prefs.getInt('stand');
    if (ms != null) stand = DateTime.fromMillisecondsSinceEpoch(ms);
    _grund = grundLesen(await rootBundle.loadString('assets/daten/grund.json'));
    _neuMischen();
    try {
      ordner ??= await getApplicationCacheDirectory();
      await _ausCache();
    } catch (e) {
      debugPrint('Cache nicht lesbar: $e');
    }
    if (stand == null || jetzt().difference(stand!) > _alleWie || _teile.isEmpty) {
      await laden();
    }
  }

  /// Beim Zurückkehren in die App: Vorbeies ausblenden, Altes neu laden.
  Future<void> auffrischen() async {
    if (_grund.isEmpty || laedt) return;
    _neuMischen();
    if (stand == null || jetzt().difference(stand!) > _alleWie) await laden();
  }

  Future<void> laden() async {
    if (laedt) return;
    laedt = true;
    fehler = {};
    notifyListeners();
    final h = heute;
    DateTime plus(int n) => DateTime(h.year, h.month, h.day + n);
    // Die erste Woche ist schnell da, die weiteren Blöcke dauern länger.
    await _linz('linz_0', h, plus(7));
    await Future.wait([
      _linz('linz_1', plus(8), plus(30)),
      _linz('linz_2', plus(31), plus(60)),
      _linz('linz_3', plus(61), plus(90)),
      if (ticketmasterAktiv) _ticketmaster(h),
    ]);
    if (fehler.isEmpty) {
      stand = jetzt();
      await _prefs.setInt('stand', stand!.millisecondsSinceEpoch);
    }
    laedt = false;
    notifyListeners();
  }

  Future<void> _linz(String teil, DateTime von, DateTime bis) async {
    try {
      final r = await _client.get(linzAdresse(von, bis)).timeout(const Duration(seconds: 60));
      if (r.statusCode != 200) throw HttpException('Status ${r.statusCode}');
      _teile[teil] = await compute(linzLesen, r.bodyBytes);
      _neuMischen();
      await _merken('$teil.xml', r.bodyBytes);
    } catch (e) {
      debugPrint('Linztermine: $e');
      fehler = {...fehler, quelleLinz};
    }
  }

  Future<void> _ticketmaster(DateTime ab) async {
    try {
      // Die Schnittstelle erlaubt höchstens 1000 Treffer pro Abfrage.
      var seiten = 1;
      for (var s = 0; s < seiten && s < 5; s++) {
        final r = await _client
            .get(ticketmasterAdresse(_schluessel, ab, s))
            .timeout(const Duration(seconds: 30));
        // Adresse nie ausgeben, sie enthält den Schlüssel.
        if (r.statusCode != 200) throw HttpException('Status ${r.statusCode}');
        final (liste, n) = ticketmasterLesen(r.body);
        seiten = n;
        _teile['tm_$s'] = liste;
        _neuMischen();
        await _merken('tm_$s.json', r.bodyBytes);
      }
      for (var s = seiten; s < 5; s++) {
        await _tmWeg(s);
      }
    } catch (e) {
      debugPrint('Ticketmaster: ${e is HttpException ? e.message : e.runtimeType}');
      fehler = {...fehler, quelleTicketmaster};
    }
  }

  Future<void> _tmWeg(int s) async {
    _teile.remove('tm_$s');
    final f = File('${ordner?.path}/tm_$s.json');
    if (ordner != null && await f.exists()) await f.delete();
  }

  Future<void> _merken(String datei, List<int> bytes) async {
    if (ordner == null) return;
    try {
      await File('${ordner!.path}/$datei').writeAsBytes(bytes);
    } catch (e) {
      debugPrint('Cache nicht schreibbar: $e');
    }
  }

  Future<void> _ausCache() async {
    for (var i = 0; i < 4; i++) {
      final f = File('${ordner!.path}/linz_$i.xml');
      if (await f.exists()) _teile['linz_$i'] = await compute(linzLesen, await f.readAsBytes());
    }
    if (ticketmasterAktiv) {
      for (var i = 0; i < 5; i++) {
        final f = File('${ordner!.path}/tm_$i.json');
        if (await f.exists()) _teile['tm_$i'] = ticketmasterLesen(await f.readAsString()).$1;
      }
    }
    _neuMischen();
  }

  void _neuMischen() {
    final n = jetzt();
    alle = [
      for (final e in mischen([..._grund, ..._teile.values.expand((t) => t)]))
        if (e.istAusflug)
          e
        else if (e.termine.where((t) => !t.vorbei(n)).toList() case final t when t.isNotEmpty)
          e.mitTerminen(t),
    ];
    notifyListeners();
  }

  void merken(String id) {
    gemerkt = gemerkt.contains(id) ? ({...gemerkt}..remove(id)) : {...gemerkt, id};
    unawaited(_prefs.setStringList('gemerkt', gemerkt.toList()));
    notifyListeners();
  }

  Future<void> schluesselSetzen(String s) async {
    await _prefs.setString('tm_key', s.trim());
    if (!ticketmasterAktiv) {
      for (var i = 0; i < 5; i++) {
        await _tmWeg(i);
      }
      _neuMischen();
    }
    await laden();
  }
}
