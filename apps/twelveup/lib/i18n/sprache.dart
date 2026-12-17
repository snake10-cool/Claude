import 'package:flutter/material.dart';

import 'en.dart';
import 'at.dart';

/// Sprachen von TwelveUp. Deutsch ist die Ausgangssprache im Code,
/// Englisch und Österreichisch liegen als Übersetzungstabellen daneben.
/// Fehlt eine Übersetzung, kommt beim Österreichischen Deutsch,
/// sonst der deutsche Text.
enum AppSprache {
  system('Wie das Handy', null),
  de('Deutsch', Locale('de')),
  en('English', Locale('en')),
  at('Österreichisch (experimentell)', Locale('de', 'AT'));

  const AppSprache(this.titel, this.locale);
  final String titel;
  final Locale? locale;
}

/// Aktuell angezeigte Sprache: 'de', 'en' oder 'at'.
String sprachCode = 'en';

void spracheSetzen(AppSprache s, Locale? handy) {
  switch (s) {
    case AppSprache.de:
      sprachCode = 'de';
    case AppSprache.en:
      sprachCode = 'en';
    case AppSprache.at:
      sprachCode = 'at';
    case AppSprache.system:
      final c = handy?.languageCode;
      // Österreichisch ist nur zum Spaß und nie automatisch eingestellt.
      sprachCode = c == 'de' ? 'de' : 'en';
  }
}

Locale get aktuelleLocale => switch (sprachCode) {
  'de' => const Locale('de'),
  'at' => const Locale('de', 'AT'),
  _ => const Locale('en'),
};

/// Übersetzt einen deutschen Text. Platzhalter wie {n} ersetzt [werte].
String tr(String deutsch, [Map<String, Object>? werte]) {
  var t = switch (sprachCode) {
    'en' => englisch[deutsch] ?? deutsch,
    'at' => oesterreichisch[deutsch] ?? deutsch,
    _ => deutsch,
  };
  if (werte != null) {
    werte.forEach((k, v) => t = t.replaceAll('{$k}', '$v'));
  }
  return t;
}
