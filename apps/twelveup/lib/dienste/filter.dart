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
}
