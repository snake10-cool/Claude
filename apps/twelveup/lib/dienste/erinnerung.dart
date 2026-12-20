import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_daten;
import 'package:timezone/timezone.dart' as tz;

import '../i18n/sprache.dart';

/// Tägliche Erinnerung um 18 Uhr, solange man laufende Tests hat.
/// In den Einstellungen ausschaltbar.
class Erinnerung {
  Erinnerung._();
  static final instanz = Erinnerung._();

  static const _id = 12;
  static const stunde = 18;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _bereit = false;

  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _starten() async {
    if (_bereit) return;
    tz_daten.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _bereit = true;
  }

  /// Plant die Erinnerung neu oder löscht sie. Wird bei jedem Öffnen
  /// aufgerufen, damit Sommer- und Winterzeit stimmen.
  Future<void> planen({required bool an, required int offeneTests}) async {
    if (!_android) return;
    try {
      await _starten();
      await _plugin.cancel(id: _id);
      if (!an || offeneTests == 0) return;
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      final jetzt = DateTime.now();
      var termin = DateTime(jetzt.year, jetzt.month, jetzt.day, stunde);
      if (!termin.isAfter(jetzt)) termin = termin.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        id: _id,
        title: tr('Zeit zum Testen'),
        body: tr(
          '{n} Apps warten heute auf dich. Sonst gibt es einen Strike.',
          {'n': offeneTests},
        ),
        scheduledDate: tz.TZDateTime.from(termin, tz.UTC),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'erinnerung',
            tr('Tägliche Erinnerung'),
            channelDescription: tr('Erinnert an deine Tests des Tages'),
            importance: Importance.defaultImportance,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('Erinnerung nicht geplant: $e');
    }
  }
}
