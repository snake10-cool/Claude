/// Automatischer Wortfilter für Chats, Feedback und App-Texte.
///
/// Ersetzt Schimpfwörter durch Sternchen. Dazu kommen Melden (ab 3
/// Meldungen wird ausgeblendet) und der Admin-Bereich, weil Google bei
/// Chats verlangt, dass Meldungen auch bearbeitet werden.
class Filter {
  Filter._();

  static const _woerter = [
    // Englisch
    'fuck', 'shit', 'bitch', 'asshole', 'bastard', 'cunt', 'dick', 'whore',
    'slut', 'retard', 'nigger', 'nigga', 'faggot',
    // Deutsch
    'scheiße', 'scheisse', 'arschloch', 'fotze', 'hurensohn', 'wichser',
    'schlampe', 'missgeburt', 'spast', 'behindert', 'schwuchtel',
    // Österreichisch
    'oaschloch', 'gschissn', 'trottl',
  ];

  static final _muster = RegExp(
    '(${_woerter.map(RegExp.escape).join('|')})',
    caseSensitive: false,
    unicode: true,
  );

  static String saeubern(String text) =>
      text.replaceAllMapped(_muster, (m) => '*' * m[0]!.length);

  static bool enthaelt(String text) => _muster.hasMatch(text);

  /// Müll-Erkennung für Beta-Feedback. Wirft nur offensichtlichen Unsinn
  /// raus (Buchstabensalat, Beleidigungen, zu kurz). Alles andere prüft
  /// der Entwickler selbst. Gibt den Grund zurück oder null.
  static String? muell(String text, {int mindestZeichen = 20}) {
    final t = text.trim();
    if (enthaelt(t)) return 'Bitte ohne Beleidigungen.';
    if (t.length < mindestZeichen) return 'Schreib etwas ausführlicher.';
    final woerter = t.split(RegExp(r'\s+')).where((w) => w.length > 1).toList();
    if (woerter.length < 4) return 'Schreib in ganzen Sätzen.';
    if (RegExp(r'(.)\1{4,}').hasMatch(t)) {
      return 'Das sieht nach Buchstabensalat aus.';
    }
    final buchstaben = t.toLowerCase().replaceAll(RegExp(r'[^a-zäöüß]'), '');
    if (buchstaben.isEmpty) return 'Das sieht nach Buchstabensalat aus.';
    final vokale = buchstaben.replaceAll(RegExp(r'[^aeiouäöüy]'), '').length;
    if (vokale / buchstaben.length < .2) {
      return 'Das sieht nach Buchstabensalat aus.';
    }
    if (woerter.toSet().length < woerter.length / 2) {
      return 'Bitte nicht immer dasselbe Wort.';
    }
    return null;
  }
}
