import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Zugriff auf Android-Funktionen über den Kanal in `MainActivity.kt`:
/// Nutzungszugriff (wie lange waren Test-Apps heute offen) und Geräte-ID.
///
/// Gelesen werden nur die Pakete, die man übergibt – also nur die Apps,
/// die man in TwelveUp testet. Alles andere bleibt am Handy.
class Nutzung {
  Nutzung._();
  static final instanz = Nutzung._();

  static const _kanal = MethodChannel('twelveup/geraet');

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> hatZugriff() async {
    if (!_android) return false;
    try {
      return await _kanal.invokeMethod<bool>('hatNutzungszugriff') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> einstellungenOeffnen() async {
    if (!_android) return;
    try {
      await _kanal.invokeMethod('nutzungszugriffOeffnen');
    } catch (_) {}
  }

  /// Minuten im Vordergrund seit heute 0 Uhr, je Paket.
  Future<Map<String, int>> minutenHeute(List<String> pakete) async {
    if (!_android || pakete.isEmpty) return {};
    try {
      final r = await _kanal.invokeMapMethod<String, int>('minutenHeute', {
        'pakete': pakete,
      });
      return r ?? {};
    } catch (_) {
      return {};
    }
  }

  /// Feste ID pro Handy und App-Signatur. Bleibt nach Neuinstallation
  /// gleich, ändert sich nur beim Zurücksetzen des Handys.
  Future<String?> geraeteId() async {
    if (!_android) return null;
    try {
      return await _kanal.invokeMethod<String>('geraeteId');
    } catch (_) {
      return null;
    }
  }

  /// Handy-Modell und Android-Version (für die Geräte-Übersicht).
  Future<(String, int)?> geraetInfo() async {
    if (!_android) return null;
    try {
      final r = await _kanal.invokeMapMethod<String, Object>('geraetInfo');
      if (r == null) return null;
      return ('${r['modell'] ?? ''}', (r['android'] as int?) ?? 0);
    } catch (_) {
      return null;
    }
  }
}
