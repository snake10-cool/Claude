import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/fische.dart';

/// Profilrahmen und Titel für die Top 10 der Monatswertung (ab 1.1).
///
/// Grundlage ist das zuletzt vergebene Monatsergebnis in `konfig/gewinne`
/// (`ergebnisse.{yyyy-mm}.sieger`). Hat der Admin im Monatsthema eine
/// Fischart (`themen.{yyyy-mm}.fischId`) eingetragen, heißt der Titel z. B.
/// „Hecht-König März“, sonst „Top 10 März“.

const monatsNamen = ['Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni',
  'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];

/// Rahmenfarbe nach Platz.
enum RahmenArt { gold, silber, bronze }

class RahmenTitel {
  const RahmenTitel({
    required this.platz,
    required this.monat,
    required this.titel,
    this.emoji = '',
  });

  final int platz;

  /// Monat im Format yyyy-mm.
  final String monat;
  final String titel;

  /// Emoji des Monatsthemas (falls bekannt).
  final String emoji;

  /// Platz 1–3 Gold, 4–5 Silber, 6–10 Bronze.
  RahmenArt get art => platz <= 3
      ? RahmenArt.gold
      : platz <= 5
          ? RahmenArt.silber
          : RahmenArt.bronze;

  /// Goldenes Abzeichen (statt eines eigenen App-Symbols) für Platz 1–3.
  bool get golden => art == RahmenArt.gold;
}

/// Titel für einen Platz, z. B. „Hecht-König März“ oder „Top 10 März“.
String rahmenTitelText(String monat, {String? fischName}) {
  final nr = int.tryParse(monat.split('-').last) ?? 0;
  final name = nr >= 1 && nr <= 12 ? monatsNamen[nr - 1] : monat;
  return fischName == null || fischName.isEmpty
      ? 'Top 10 $name'
      : '$fischName-König $name';
}

/// Liest aus `konfig/gewinne` die Titel des zuletzt vergebenen Monats
/// (uid → Titel). Unbrauchbare Einträge werden übersprungen.
Map<String, RahmenTitel> rahmenAus(Map<String, dynamic>? gewinne,
    {String? Function(String fischId)? fischName}) {
  final ergebnisse = gewinne?['ergebnisse'];
  if (ergebnisse is! Map || ergebnisse.isEmpty) return const {};
  final monate = [
    for (final k in ergebnisse.keys)
      if (k is String && RegExp(r'^\d{4}-\d{2}$').hasMatch(k)) k,
  ]..sort();
  if (monate.isEmpty) return const {};
  final monat = monate.last;
  final e = ergebnisse[monat];
  if (e is! Map) return const {};
  final thema = (gewinne?['themen'] as Map?)?[monat];
  final fischId = thema is Map ? thema['fischId'] : null;
  final name = fischId is String && fischId.isNotEmpty
      ? (fischName ?? (id) => fischById(id)?.name)(fischId)
      : null;
  final emoji = thema is Map && thema['emoji'] is String
      ? thema['emoji'] as String
      : '';
  final titel = rahmenTitelText(monat, fischName: name);
  final ergebnis = <String, RahmenTitel>{};
  for (final s in (e['sieger'] is List ? e['sieger'] as List : const [])) {
    if (s is! Map) continue;
    final uid = s['uid'], platz = s['platz'];
    if (uid is! String || uid.isEmpty || platz is! num) continue;
    if (platz < 1 || platz > 10) continue;
    ergebnis[uid] = RahmenTitel(
        platz: platz.toInt(), monat: monat, titel: titel, emoji: emoji);
  }
  return ergebnis;
}

/// Hält die aktuellen Titel (ein Listener für alle Profile und Namen).
class ProfilRahmen extends ChangeNotifier {
  ProfilRahmen._();
  static final instanz = ProfilRahmen._();

  Map<String, RahmenTitel> _titel = const {};
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _abo;

  void starten() {
    _abo ??= FirebaseFirestore.instance
        .doc('konfig/gewinne')
        .snapshots()
        .listen((s) => setzen(rahmenAus(s.data())),
            onError: (Object e) => debugPrint('Profilrahmen: $e'));
  }

  @visibleForTesting
  void setzen(Map<String, RahmenTitel> titel) {
    _titel = titel;
    notifyListeners();
  }

  RahmenTitel? von(String uid) => _titel[uid];
}

final profilRahmen = ProfilRahmen.instanz;
