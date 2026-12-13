import 'package:flutter/material.dart';

import '../i18n/sprache.dart';
import 'widgets.dart';

/// Teilnahmebedingungen der Monatswertung (Text in der App).
class TeilnahmeScreen extends StatelessWidget {
  const TeilnahmeScreen({super.key});

  static const abschnitte = <(String, String)>[
    (
      'Veranstalter',
      'Die Monatswertung wird vom Betreiber der App Austro Angler '
          'veranstaltet (Kontakt siehe Impressum). Google und andere '
          'Plattformen sind keine Sponsoren und stehen in keiner Verbindung '
          'mit dem Gewinnspiel.',
    ),
    (
      'Teilnahme',
      'Teilnehmen kann jeder mit Konto, kostenlos und ohne Kauf. Es zählen '
          'öffentlich geteilte Fänge des jeweiligen Monats. Mindestalter 14 '
          'Jahre – wer jünger ist, braucht die Einwilligung der Eltern bzw. '
          'Erziehungsberechtigten.',
    ),
    (
      'Wertung und Gewinne',
      'Die Plätze ergeben sich aus den Punkten der Monatsrangliste. Die Top '
          '10 werden vor der Vergabe von Hand geprüft. Unglaubwürdige, '
          'verbotene oder manipulierte Fänge werden nicht gewertet. Premium-'
          'Tage werden automatisch gutgeschrieben. Eine Barablöse ist nicht '
          'möglich.',
    ),
    (
      'Datenschutz',
      'Für die Wertung verwenden wir nur deinen @Nutzernamen, deine '
          'öffentlich geteilten Fänge und deine Punkte. Gewinner werden mit '
          '@Nutzernamen in der App angezeigt. Mehr in der '
          'Datenschutzerklärung.',
    ),
    (
      'Haftung',
      'Alle Angaben ohne Gewähr. Der Veranstalter kann die Wertung '
          'aus wichtigem Grund ändern oder beenden.',
    ),
    (
      'Rechtsweg',
      'Der Rechtsweg ist ausgeschlossen. Es gilt österreichisches Recht.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('Teilnahmebedingungen')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (titel, inhalt) in abschnitte) ...[
            T(titel, style: text.titleMedium),
            const SizedBox(height: 4),
            T(inhalt),
            const SizedBox(height: 16),
          ],
          TextButton(
            onPressed: () => webseiteOeffnen('datenschutz'),
            child: const T('Datenschutzerklärung öffnen'),
          ),
        ],
      ),
    );
  }
}
