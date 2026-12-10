import 'package:flutter/material.dart';

import 'en.dart';

/// Sprache der App. Deutsch ist die Ausgangssprache: Jeder Text steht im Code
/// auf Deutsch, Übersetzungen liegen in `en.dart` (Deutsch → Englisch).
/// Fehlt eine Übersetzung, erscheint einfach der deutsche Text.
enum Sprache {
  system('Wie das Handy', null),
  de('Deutsch', Locale('de')),
  en('English', Locale('en'));

  const Sprache(this.titel, this.locale);
  final String titel;

  /// `null` = Sprache des Handys (Deutsch, sonst Englisch).
  final Locale? locale;
}

const sprachLocales = [Locale('de'), Locale('en')];

/// Handy-Sprache → App-Sprache: Deutsch bleibt Deutsch, alles andere Englisch.
Locale spracheAufloesen(Locale? handy, Iterable<Locale> _) =>
    handy?.languageCode == 'de' ? const Locale('de') : const Locale('en');

/// Aktuell angezeigte Sprache ('de' oder 'en'). Setzt die App beim Bauen.
String sprachCode = 'de';

bool get englisch => sprachCode == 'en';

/// Übersetzt einen deutschen Text in die aktuelle Sprache.
String tr(String deutsch) =>
    englisch ? (en[deutsch] ?? en[deutsch.trim()] ?? deutsch) : deutsch;

/// Übersetzt eine Vorlage mit `{}`-Platzhaltern, z. B.
/// `trx('{} Fänge', [5])` → „5 Fänge“ / „5 catches“.
String trx(String vorlage, List<Object?> werte) {
  var i = 0;
  return tr(vorlage).replaceAllMapped(
      '{}', (_) => i < werte.length ? '${werte[i++]}' : '');
}

/// Wie [Text], aber übersetzt – und baut sich bei Sprachwechsel neu.
/// Bleibt `const`-fähig, deshalb überall statt `Text('…')` verwendbar.
class T extends StatelessWidget {
  const T(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.softWrap,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    Localizations.maybeLocaleOf(context); // bei Sprachwechsel neu bauen
    return Text(
      tr(data),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      softWrap: softWrap,
    );
  }
}
