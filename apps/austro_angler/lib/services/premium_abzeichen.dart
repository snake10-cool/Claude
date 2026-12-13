import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Wer Premium hat (öffentliches ⭐-Abzeichen) – aus `premium` (geschenkt,
/// gewonnen) und `abo` (über Google Play gekauft). Ein Listener für alle.
class PremiumAbzeichen extends ChangeNotifier {
  PremiumAbzeichen._();
  static final instanz = PremiumAbzeichen._();

  final _premium = <String, DateTime>{};
  final _abo = <String, String>{};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _a;
  // ignore: unused_field
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _b;

  void starten() {
    if (_a != null) return;
    final db = FirebaseFirestore.instance;
    _a = db.collection('premium').snapshots().listen((s) {
      _premium
        ..clear()
        ..addAll({
          for (final d in s.docs)
            if (d.data()['bis'] is Timestamp)
              d.id: (d.data()['bis'] as Timestamp).toDate(),
        });
      notifyListeners();
    }, onError: (Object e) => debugPrint('Abzeichen: $e'));
    _b = db.collection('abo').snapshots().listen((s) {
      _abo
        ..clear()
        ..addAll({
          for (final d in s.docs) d.id: d.data()['produkt'] as String? ?? '',
        });
      notifyListeners();
    }, onError: (Object e) => debugPrint('Abzeichen: $e'));
  }

  bool hat(String uid) =>
      _abo.containsKey(uid) ||
      (_premium[uid]?.isAfter(DateTime.now()) ?? false);

  /// Für das Admin-Panel: Zahlen zu Premium.
  ({int abosMonat, int abosJahr, int geschenkt, int lebenslang}) zahlen() {
    final jetzt = DateTime.now();
    final aktivGeschenkt =
        _premium.entries.where((e) => e.value.isAfter(jetzt)).toList();
    return (
      abosMonat: _abo.values.where((p) => p == 'premium_monat').length,
      abosJahr: _abo.values.where((p) => p == 'premium_jahr').length,
      geschenkt:
          aktivGeschenkt.where((e) => e.value.year < 2100).length,
      lebenslang:
          aktivGeschenkt.where((e) => e.value.year >= 2100).length,
    );
  }
}

final premiumAbzeichen = PremiumAbzeichen.instanz;
