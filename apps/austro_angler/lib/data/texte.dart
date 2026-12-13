/// Bildschirmtexte, die der Admin aus der Ferne überschreiben kann
/// (Firestore `konfig/app` → `texte: {schlüssel: 'Neuer Text'}`).
///
/// Neuen Text fernsteuerbar machen: hier einen Eintrag ergänzen und an der
/// Stelle im Bildschirm `fernText('schlüssel')` statt des festen Textes
/// verwenden. Ohne Wert in Firestore gilt immer der Standard von hier.
const fernTexteStandard = <String, ({String wo, String text})>{
  'neu.label': (
    wo: 'Was ist neu – kleine Zeile oben (leer = „Update 1.x – Name“)',
    text: '',
  ),
  'neu.titel': (wo: 'Was ist neu – Überschrift (leer = keine)', text: ''),
  'premium.hinweis': (
    wo: 'Premium – Hinweis zu Preis und Gratis-Zeit',
    text: 'Bis zum Start im Google Play Store sind alle ⭐-Funktionen für '
        'alle gratis. Danach: 3,99 € im Monat oder 29,99 € im Jahr, vorher '
        '7 Tage gratis testen.',
  ),
  'wuensche.hinweis': (
    wo: 'Wünsche – Hinweis ohne Online-Funktionen',
    text: 'Hier kannst du bald Wünsche für die App abschicken – sobald die '
        'Online-Funktionen aktiv sind.',
  ),
  'heute.hinweis': (
    wo: 'Heute – zusätzlicher Hinweis oben (leer = keiner)',
    text: '',
  ),
};
