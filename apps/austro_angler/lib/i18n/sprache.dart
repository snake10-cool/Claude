import 'package:flutter/material.dart';

import 'en.dart';
import 'uebersetzungen.dart';

/// Sprache der App. Deutsch ist die Ausgangssprache: Jeder Text steht im Code
/// auf Deutsch, Übersetzungen liegen in `uebersetzungen.dart`
/// (Deutsch → andere Sprache). Fehlt eine Übersetzung, kommt Englisch,
/// sonst der deutsche Text.
enum Sprache {
  system('Wie das Handy', null),
  de('Deutsch', Locale('de')),
  en('English', Locale('en')),
  it('Italiano', Locale('it')),
  sl('Slovenščina', Locale('sl')),
  hr('Hrvatski', Locale('hr')),
  hu('Magyar', Locale('hu')),
  cs('Čeština', Locale('cs')),
  sk('Slovenčina', Locale('sk')),
  pl('Polski', Locale('pl')),
  ro('Română', Locale('ro')),
  fr('Français', Locale('fr')),
  es('Español', Locale('es')),
  nl('Nederlands', Locale('nl')),
  tr('Türkçe', Locale('tr')),
  pt('Português', Locale('pt')),
  da('Dansk', Locale('da')),
  sv('Svenska', Locale('sv')),
  uk('Українська', Locale('uk')),
  bg('Български', Locale('bg')),
  sr('Srpski', Locale('sr'));

  const Sprache(this.titel, this.locale);
  final String titel;

  /// `null` = Sprache des Handys (falls unterstützt, sonst Englisch).
  final Locale? locale;
}

final sprachLocales = [
  for (final s in Sprache.values)
    if (s.locale != null) s.locale!,
];

/// Handy-Sprache → App-Sprache: unterstützte Sprachen bleiben, sonst Englisch.
Locale spracheAufloesen(Locale? handy, Iterable<Locale> _) {
  final code = handy?.languageCode;
  return sprachLocales.firstWhere((l) => l.languageCode == code,
      orElse: () => const Locale('en'));
}

/// Aktuell angezeigte Sprache (z. B. 'de', 'en'). Setzt die App beim Bauen.
String sprachCode = 'de';

bool get englisch => sprachCode == 'en';

/// Aus der Ferne geänderte Texte: „Sprache|deutscher Originaltext“ → neuer
/// Text. Wird von der Fern-Konfig gesetzt.
final textAenderungen = <String, String>{};

/// Zählt jede Änderung, damit sich sichtbare Texte neu bauen.
final textStand = ValueNotifier<int>(0);

/// Übersetzt einen deutschen Text in die aktuelle Sprache.
String tr(String deutsch) {
  final eigen = textAenderungen['$sprachCode|$deutsch'];
  if (eigen != null) return eigen;
  if (sprachCode == 'de') return deutsch;
  String? suche(Map<String, String>? m) => m?[deutsch] ?? m?[deutsch.trim()];
  return suche(uebersetzungen[sprachCode]) ?? suche(en) ?? deutsch;
}

/// Übersetzt eine Vorlage mit `{}`-Platzhaltern, z. B.
/// `trx('{} Fänge', [5])` → „5 Fänge“ / „5 catches“. Text-Werte werden
/// ebenfalls übersetzt (z. B. Fischnamen), Unbekanntes bleibt wie es ist.
String trx(String vorlage, List<Object?> werte) {
  var i = 0;
  String wert(Object? w) => w is String ? tr(w) : '$w';
  return tr(vorlage).replaceAllMapped(
      '{}', (_) => i < werte.length ? wert(werte[i++]) : '');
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
    return ValueListenableBuilder<int>(
      valueListenable: textStand,
      builder: (context, _, _) => Text(
        tr(data),
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
        softWrap: softWrap,
      ),
    );
  }
}
