# Plan Version 1.1 – erstes Update (Ende Jänner / Anfang Februar 2027)

Rhythmus: **einmal im Monat ein Update**, Patches und Fixes zwischendurch nach Bedarf.

Reihenfolge: **erst 6 neue Sprachen** (pt, da, sv, uk, bg, sr → 20 Sprachen),
**dann der Rest von 1.1**. Gebaut wird nur auf Kommando.

## Länder
- **Bayern (ganz):** alle benannten Gewässer aus OpenStreetMap.
- **Südtirol + Trentino.**
- Wie Österreich: Gewässer, Schonzeiten und Brittelmaße aus den Gesetzen
  (AVBayFiG; Landesgesetze Südtirol/Trentino), mit Quelle. Recherche im Web ist erlaubt.
- Geprüfte Gewässer (✅ mit Lizenz/Preis): kommen über die Community („Preis ergänzen“).
- Info-Seite pro Land zu Lizenz/Fischereischein, auch für Gäste.
- Prüfungsfragen Bayern (Staatliche Fischerprüfung) schon in 1.4.

## App
- Neue Fischarten (z. B. Marmorierte Forelle) ins Lexikon, mit Bild, Merkmalen und Schonzeit.
- Grenzgewässer (z. B. Inn): Hinweis, dass je nach Ufer andere Regeln und Lizenzen gelten.
- Untertitel/Store-Name: **„Austro Angler – AT & mehr“**.
- Land: automatisch über den Heimatort **und** Filter „Land“ bei den Gewässern.
- Ortsnamen in Südtirol/Trentino: Anzeige wählbar (Deutsch / Italienisch / beides).
- Premium: gleiche Regeln wie in Österreich, was dort ⭐ ist, bleibt ⭐.

## Community / Fairness
- Keine Trennung nach Land. Flagge 🇦🇹/🇩🇪/🇮🇹 pro Fang (Land des Gewässers) in Feed und Rangliste.
- Rangliste standardmäßig nach **Punkten**: Länge relativ zur Fischart im
  jeweiligen Land (100 = typischer Fisch). Zuerst nach Literaturwerten, später
  nach Community-Durchschnitt pro Land.
- Zusätzlicher Tab **„Größte in cm“**, pro Fischart.
- Monats-Challenge: **Top 3** gewinnen, die Preise legt der Admin jeden Monat neu fest (Text und Bild pro Platz).
  Beitrag im Feed (und Push), wenn der Monat startet und wer gewonnen hat.

## Monatsgewinne (Top 50)
| Platz | Gewinn |
|---|---|
| 1–3 | Hauptpreis (Admin legt fest), 3/2/1 Monate Premium, Pokal Gold/Silber/Bronze dauerhaft im Profil, Beitrag „Sieger des Monats“ |
| 4–5 | 1 Monat Premium, goldener Profilrahmen (1 Monat), eigenes Abzeichen |
| 6–10 | 2 Wochen Premium, silberner Profilrahmen, Abzeichen „Top 10“ |
| 11–50 | 1 Woche Premium, Abzeichen „Top 50“, Bonus-XP, Verlosung eines Sachpreises |

- Top-10-Extras: Profilrahmen, Titel beim Namen (z. B. „Hecht-König März“),
  eigenes goldenes App-Symbol, bester Fang im Rampenlicht oben im Feed.
- Gegen Schummeln: Foto-Pflicht für die Wertung, Admin prüft die Top 10 vor der Vergabe, Melden-Knopf.
- Benachrichtigung: in der App (Konfetti) **und** per E-Mail. E-Mail braucht eine
  Cloud Function mit Mail-Dienst; vor dem Deploy fragen.
- Sachpreise: Adresse wird in der App abgefragt. Danach den Datensicherheits-Fragebogen
  anpassen (Adresse, optional). Dazu kommen Teilnahmebedingungen und der Hinweis
  „Google ist kein Sponsor“.

## Weitere Neuerungen 1.4
- **Urlaubsmodus:** Reiseziel wählen und sehen, welche Lizenz du brauchst, welche Schonzeiten gelten und welche Gewässer in der Nähe sind.
- **Köder-Tipps:** pro Fisch und Jahreszeit, plus Erfahrungen der Community.
- **Lizenz-Erinnerung:** Ablaufdatum der Fischerkarte/Lizenz speichern und rechtzeitig erinnern.
- **Fangverbot-Alarm:** Warnung beim Eintragen, wenn der Fisch gerade Schonzeit hat oder untermaßig ist.

## Update Gewinne (Feedback)
- Premium bleibt fester Teil der Gewinne, dazu kommen wechselnde Sammel-Gewinne
  (Monats-Pokal, Saison-Design, Titel, Sammelkarte, Sponsorpreise).
- Monatsthema passend zur Saison; die Stufe (Bronze/Silber/Gold) wird erst am
  Monatsende nach Teilnehmern und Stärke der Fänge festgelegt; Mindestgröße pro Platz.
- Keine Noten oder Bewertungen bei Fängen im Profil.
- **Admin: Premium verschenken** – für 1 Monat, 1 Jahr oder **lebenslang**
  (z. B. für Freunde), jederzeit widerrufbar. Läuft über das Konto, nicht über Google Play.

## Update Rangliste (Feedback 10.12. abends)
- **Eine** gemeinsame Rangliste (nicht pro Fisch). Punkte pro Fang aus:
  Fischart, Länge im Vergleich zur typischen Länge der Art, Seltenheit der Art
  im jeweiligen Gewässer und Land, Jahreszeit (Schonzeit/Saison), Monatsstärke.
- Tab „Größte in cm“ pro Fischart bleibt zusätzlich.
- **Automatische Prüfung** der Fänge (Plausibilität: Länge/Gewicht passend zur Art,
  Foto vorhanden, Datum, Schonzeit/Brittelmaß, Doppel-Fänge). Nur Auffälliges
  landet beim Admin; der Rest wird automatisch gewertet.
