import 'zahlen.dart';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/haeufigkeit.dart';
import '../models/bundesland.dart';
import '../models/fang.dart';
import 'alle_gewaesser.dart';

/// Seltenheit einer Art *genau in diesem Gewässer* – mit echten Fängen.
///
/// Zählt per Firestore-`count()` (1 Lesezugriff pro 1000 Fänge), wie viele
/// öffentliche Fänge es am Gewässer gibt und wie viele davon diese Art sind.
/// Gemischt mit der Fach-Schätzung (`haeufigkeit.dart`): Je mehr Fänge ein
/// Gewässer hat, desto mehr zählen die echten Zahlen.
/// Zahlen werden 7 Tage am Gerät gemerkt, damit es billig bleibt.
class Seltenheit {
  Seltenheit._();
  static final instanz = Seltenheit._();

  static Duration get _gueltig => Duration(days: zahl('seltenheitTage'));
  final _db = FirebaseFirestore.instance;
  Map<String, dynamic>? _cache;

  Future<Map<String, dynamic>> _ladeCache() async {
    if (_cache != null) return _cache!;
    try {
      final p = await SharedPreferences.getInstance();
      _cache = jsonDecode(p.getString('seltenheitCache') ?? '{}') as Map<String, dynamic>;
    } catch (_) {
      _cache = {};
    }
    return _cache!;
  }

  Future<void> _speichereCache() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('seltenheitCache', jsonEncode(_cache));
    } catch (_) {}
  }

  Future<int?> _zaehlen(String schluessel, Query<Map<String, dynamic>> q) async {
    final c = await _ladeCache();
    final e = c[schluessel] as List?;
    final jetzt = DateTime.now().millisecondsSinceEpoch;
    if (e != null && jetzt - (e[1] as int) < _gueltig.inMilliseconds) {
      return e[0] as int;
    }
    try {
      final n = (await q.count().get()).count ?? 0;
      c[schluessel] = [n, jetzt];
      return n;
    } catch (_) {
      return e?[0] as int?;
    }
  }

  /// Faktor (0,6–2,5) für jeden Fang, Schlüssel = Fang-ID.
  Future<Map<String, double>> fuer(Iterable<Fang> faenge) async {
    try {
      await alleGewaesser.laden();
    } catch (_) {}
    final ergebnis = <String, double>{};
    for (final f in faenge) {
      final name = f.gewaesser.trim();
      final land = Bundesland.ausName(f.bundesland);
      final g = name.isEmpty ? null : alleGewaesser.zuName(name);
      final arten = artenImGewaesser(
        land: g?.land ?? land,
        typ: g?.typ,
        name: name,
        // „Nur typisch“-Listen sind zu grob – dann lieber der Gewässertyp.
        fischarten: g != null && g.fischQuelle.sicher ? g.fischarten : const [],
      );
      var anteil = anteilGeschaetzt(f.fischId, arten, g?.land ?? land);
      var artenZahl = arten.length;
      if (name.isNotEmpty) {
        final faengeAm = _db.collection('faenge').where('gewaesser', isEqualTo: name);
        final gesamt = await _zaehlen('g|$name', faengeAm);
        final art = await _zaehlen('a|$name|${f.fischId}',
            faengeAm.where('fischId', isEqualTo: f.fischId));
        if (gesamt != null && art != null && gesamt > 0) {
          anteil = anteilGemischt(anteil, art, gesamt);
          // Arten, die die Community dort fängt, zählen mit.
          if (!arten.containsKey(f.fischId)) artenZahl++;
        }
      }
      ergebnis[f.id] = seltenheitsFaktor(anteil, artenZahl);
    }
    await _speichereCache();
    return ergebnis;
  }
}

final seltenheit = Seltenheit.instanz;
