import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_daten;
import 'package:timezone/timezone.dart' as tz;

import '../services/fern_konfig.dart';
import '../data/fische.dart';
import '../models/bundesland.dart';
import '../models/fisch.dart';
import '../i18n/sprache.dart';

/// Schonzeit-Wecker: Erinnerung am Morgen, wenn die Schonzeit eines Fisches
/// endet. Funktioniert am Handy (Android), am PC nicht.
class Wecker {
  Wecker._();

  static final instanz = Wecker._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _bereit = false;

  static bool get unterstuetzt =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _starten() async {
    if (_bereit || !unterstuetzt) return;
    tz_daten.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Vienna'));
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _bereit = true;
  }

  /// Sofort-Hinweis (z. B. Unwetter am geplanten Angeltag). Jeder
  /// [schluessel] wird nur einmal gemeldet.
  Future<void> hinweisEinmal(String schluessel, String titel, String text,
      {String kanal = 'warnungen',
      String kanalName = 'Wetter-Warnungen',
      String kanalText = 'Unwetter an geplanten Angeltagen'}) async {
    if (!unterstuetzt) return;
    final p = await SharedPreferences.getInstance();
    final gemeldet = p.getStringList('gemeldet') ?? const [];
    if (gemeldet.contains(schluessel)) return;
    await _starten();
    await _plugin.show(
      id: 5000 + schluessel.hashCode % 1000,
      title: titel,
      body: text,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          kanal,
          kanalName,
          channelDescription: kanalText,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
    await p.setStringList(
        'gemeldet', [...gemeldet.reversed.take(50).toList().reversed, schluessel]);
  }

  Future<Set<String>> fische() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList('wecker') ?? const []).toSet();
  }

  /// Schaltet den Wecker für einen Fisch um. Gibt den neuen Zustand zurück.
  Future<bool> umschalten(String fischId, Bundesland land) async {
    final p = await SharedPreferences.getInstance();
    final aktiv = await fische();
    final an = !aktiv.contains(fischId);
    if (an) {
      aktiv.add(fischId);
      await _starten();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } else {
      aktiv.remove(fischId);
    }
    await p.setStringList('wecker', aktiv.toList());
    await alleEinplanen(land);
    return an;
  }

  // ── Lizenzen ──

  Future<List<Lizenz>> lizenzen() async {
    final p = await SharedPreferences.getInstance();
    final roh = p.getString('lizenzen');
    if (roh == null) return [];
    return [
      for (final j in jsonDecode(roh) as List)
        Lizenz(j['name'] as String, DateTime.parse(j['ablauf'] as String)),
    ]..sort((a, b) => a.ablauf.compareTo(b.ablauf));
  }

  Future<void> lizenzenSpeichern(List<Lizenz> liste, Bundesland land) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'lizenzen',
        jsonEncode([
          for (final l in liste)
            {'name': l.name, 'ablauf': l.ablauf.toIso8601String()},
        ]));
    if (unterstuetzt && liste.isNotEmpty) {
      await _starten();
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    }
    await alleEinplanen(land);
  }

  /// Plant alle Erinnerungen (Schonzeiten und Lizenzen) neu.
  /// Erinnerung an einen geplanten Angeltag (Angelplaner). Es gibt immer nur
  /// eine – eine neue ersetzt die alte. Gibt false zurück, wenn es am Gerät
  /// keine Benachrichtigungen gibt.
  Future<bool> planerErinnern(DateTime wann, String titel, String text) async {
    if (!unterstuetzt) return false;
    await _starten();
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final p = await SharedPreferences.getInstance();
    await p.setString(
        'planer_erinnerung',
        jsonEncode(
            {'zeit': wann.toIso8601String(), 'titel': titel, 'text': text}));
    await _planerEinplanen(p);
    return true;
  }

  Future<void> _planerEinplanen(SharedPreferences p) async {
    final roh = p.getString('planer_erinnerung');
    if (roh == null) return;
    final j = jsonDecode(roh) as Map<String, dynamic>;
    final zeit = DateTime.tryParse(j['zeit'] as String? ?? '');
    if (zeit == null || zeit.isBefore(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: 9000,
      title: j['titel'] as String? ?? 'Angeltag',
      body: j['text'] as String? ?? '',
      scheduledDate: tz.TZDateTime.from(zeit, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'planer',
          'Angelplaner',
          channelDescription: 'Erinnert an deinen geplanten Angeltag',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> alleEinplanen(Bundesland land) async {
    if (!unterstuetzt) return;
    await _starten();
    await _plugin.cancelAll();
    await _planerEinplanen(await SharedPreferences.getInstance());
    final jetzt = DateTime.now();
    var id = 0;
    for (final l in await lizenzen()) {
      for (final (tageVorher, text) in [
        (30, 'läuft in 30 Tagen ab'),
        (7, 'läuft in 7 Tagen ab'),
      ]) {
        final tag = l.ablauf.subtract(Duration(days: tageVorher));
        final termin = tz.TZDateTime(tz.local, tag.year, tag.month, tag.day, 9);
        if (termin.isBefore(tz.TZDateTime.now(tz.local))) continue;
        await _plugin.zonedSchedule(
          id: 1000 + id++,
          title: '🪪 ${l.name} ${tr(text)}',
          body: trx('Gültig bis {}.{}.{} – rechtzeitig verlängern!', [l.ablauf.day, l.ablauf.month, l.ablauf.year]),
          scheduledDate: termin,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'lizenzen',
              'Lizenz-Erinnerung',
              channelDescription: 'Erinnert vor dem Ablauf von Lizenzen',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
    id = 0;
    for (final fischId in await fische()) {
      final fisch = fischById(fischId);
      final ende = fisch == null ? null : _naechstesEnde(fisch.regel(land), jetzt);
      if (ende == null) continue;
      final termin = tz.TZDateTime(tz.local, ende.year, ende.month, ende.day, 8);
      await _plugin.zonedSchedule(
        id: id++,
        title: trx('🎣 {} ist wieder offen!', [fisch!.name]),
        body: trx('Die Schonzeit in {} ist vorbei. Petri Heil! (Brittelmaß: {})', [land.name, fisch.regel(land).mindestmassText]),
        scheduledDate: termin,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'schonzeit',
            'Schonzeit-Wecker',
            channelDescription: 'Erinnert, wenn eine Schonzeit endet',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    // Fangverbot-Alarm: am Vortag, bevor die Schonzeit beginnt.
    id = 500;
    for (final fischId in funktionAn('fangverbot') ? await fische() : const <String>[]) {
      final fisch = fischById(fischId);
      final regel = fisch?.regel(land);
      if (regel == null || regel.von == null || regel.istGeschont(jetzt) != false) {
        continue;
      }
      final beginn = regel.von!.naechstes(jetzt);
      final vortag = beginn.subtract(const Duration(days: 1));
      final termin = tz.TZDateTime(tz.local, vortag.year, vortag.month, vortag.day, 18);
      if (termin.isBefore(tz.TZDateTime.now(tz.local))) continue;
      await _plugin.zonedSchedule(
        id: id++,
        title: trx('⛔ Ab morgen Schonzeit: {}', [fisch!.name]),
        body: trx('In {} geschont bis {}. Gefangene Fische schonend zurücksetzen.', [land.name, '${regel.bis}']),
        scheduledDate: termin,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'fangverbot',
            'Fangverbot-Alarm',
            channelDescription: 'Warnt am Vortag, wenn eine Schonzeit beginnt',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  /// Erster Tag nach dem Ende der nächsten Schonzeit (oder null).
  static DateTime? _naechstesEnde(Regel regel, DateTime ab) {
    if (regel.von == null || regel.bis == null) return null;
    for (var jahr = ab.year; jahr <= ab.year + 1; jahr++) {
      final ende = regel.bis!.imJahr(jahr).add(const Duration(days: 1));
      if (ende.isAfter(ab)) return ende;
    }
    return null;
  }
}

class Lizenz {
  const Lizenz(this.name, this.ablauf);

  final String name;
  final DateTime ablauf;
}
