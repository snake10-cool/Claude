import 'package:firebase_core/firebase_core.dart';

/// Zugangsdaten des Firebase-Projekts „TwelveUp“.
///
/// Solange [apiKey] leer ist, läuft die App im Demo-Modus (alles nur am
/// Handy, erfundene Nutzer). Die Werte stehen in der Firebase-Konsole unter
/// Projekteinstellungen → Allgemein → „Meine Apps“ → Android-App
/// (oder in der Datei google-services.json).
class FirebaseKonfig {
  FirebaseKonfig._();

  static const apiKey = '';
  static const appId = '';
  static const messagingSenderId = '';
  static const projectId = '';
  static const storageBucket = '';

  static bool get eingerichtet =>
      apiKey.isNotEmpty && appId.isNotEmpty && projectId.isNotEmpty;

  static const optionen = FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
  );
}
