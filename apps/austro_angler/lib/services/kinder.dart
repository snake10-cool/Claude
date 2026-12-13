import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/fische.dart';

/// Kinder-Modus (ab 1.6, Schalter `kinder`): einfache Startseite, Sticker
/// statt Punkte, Eltern-PIN zum Verlassen und Ändern, kein Feed.
class KinderModus extends ChangeNotifier {
  KinderModus._();

  static final instanz = KinderModus._();

  bool an = false;
  String? _pin;
  Set<String> sticker = {};

  /// Anzahl der Quiz-Runden mit mindestens der Hälfte richtig.
  int quizGut = 0;

  SharedPreferences? _prefs;

  Future<void> laden() async {
    try {
      final p = _prefs = await SharedPreferences.getInstance();
      an = p.getBool('kinder_an') ?? false;
      _pin = p.getString('kinder_pin');
      sticker = (p.getStringList('kinder_sticker') ?? const []).toSet();
      quizGut = p.getInt('kinder_quiz') ?? 0;
      // Ohne PIN kein Kinder-Modus (sonst käme man nicht mehr heraus).
      if (_pin == null) an = false;
    } catch (e) {
      debugPrint('Kinder-Modus: $e');
    }
    notifyListeners();
  }

  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  static bool pinGueltig(String pin) => RegExp(r'^\d{4}$').hasMatch(pin);

  bool pinRichtig(String pin) => _pin != null && pin == _pin;

  Future<void> einschalten(String pin) async {
    if (!pinGueltig(pin)) throw ArgumentError('PIN braucht 4 Ziffern');
    final p = await _p;
    _pin = pin;
    an = true;
    await p.setString('kinder_pin', pin);
    await p.setBool('kinder_an', true);
    notifyListeners();
  }

  /// Nur mit der richtigen Eltern-PIN.
  Future<bool> ausschalten(String pin) async {
    if (!pinRichtig(pin)) return false;
    an = false;
    await (await _p).setBool('kinder_an', false);
    notifyListeners();
    return true;
  }

  Future<bool> pinAendern(String alt, String neu) async {
    if (!pinRichtig(alt) || !pinGueltig(neu)) return false;
    _pin = neu;
    await (await _p).setString('kinder_pin', neu);
    return true;
  }

  Future<List<String>> _geben(Iterable<String> ids) async {
    final neu = [for (final id in ids) if (!sticker.contains(id)) id];
    if (neu.isEmpty) return neu;
    sticker = {...sticker, ...neu};
    await (await _p).setStringList('kinder_sticker', sticker.toList());
    notifyListeners();
    return neu;
  }

  /// Neuer Fang: Sticker für die Art und für die Anzahl Arten.
  Future<List<String>> nachFang(String fischId) {
    final arten = {
      for (final s in sticker)
        if (s.startsWith('fang:')) s,
      'fang:$fischId',
    }.length;
    return _geben([
      'fang:$fischId',
      for (final stufe in artenStufen)
        if (arten >= stufe) 'arten:$stufe',
    ]);
  }

  /// Quiz fertig: ab der Hälfte richtig zählt die Runde.
  Future<List<String>> nachQuiz(int punkte, int von) async {
    if (von <= 0 || punkte * 2 < von) return const [];
    quizGut++;
    await (await _p).setInt('kinder_quiz', quizGut);
    return _geben([
      for (final stufe in quizStufen)
        if (quizGut >= stufe) 'quiz:$stufe',
      if (punkte == von) 'quiz:alles',
    ]);
  }

  Future<List<String>> lexikonBesucht() => _geben(['forscher']);
}

final kinderModus = KinderModus.instanz;

const artenStufen = [3, 5, 10];
const quizStufen = [1, 3, 5, 10];

/// Alle Sticker, die man ohne Fang sammeln kann (für das Album).
final festeSticker = [
  'forscher',
  for (final s in quizStufen) 'quiz:$s',
  'quiz:alles',
  for (final s in artenStufen) 'arten:$s',
];

/// Symbol und Name eines Stickers.
(String, String) stickerInfo(String id) {
  if (id.startsWith('fang:')) {
    final f = fischById(id.substring(5));
    return ('🐟', (f?.name ?? 'Fisch').split(' (').first);
  }
  return switch (id) {
    'forscher' => ('🔎', 'Fischforscher'),
    'quiz:alles' => ('🌟', 'Alles richtig!'),
    'quiz:1' => ('🧠', 'Erstes Quiz'),
    'quiz:3' => ('🎯', '3 Quiz geschafft'),
    'quiz:5' => ('🏅', '5 Quiz geschafft'),
    'quiz:10' => ('🏆', 'Quiz-Meister'),
    'arten:3' => ('🥉', '3 Fischarten'),
    'arten:5' => ('🥈', '5 Fischarten'),
    'arten:10' => ('🥇', '10 Fischarten'),
    _ => ('⭐', id),
  };
}
