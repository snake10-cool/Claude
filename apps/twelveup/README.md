# TwelveUp

Tester-Tausch für Googles Regel „12 Tester, 14 Tage“. Entwickler testen gegenseitig ihre Apps und sammeln dabei Punkte.

## Was drin ist

- **Schnelltest-Liste**: App installieren, 2 Minuten testen, wieder löschen. 8 Punkte.
- **16-Tage-Liste**: fest eintragen und 16 Tage jeden Tag testen. 6 Punkte pro Tag plus Bonus.
- **Schwärme** (Gruppen): 16 Leute testen 16 Tage lang die Apps der anderen, mindestens 12 von 15 pro Tag. Beitritt 300 Punkte, eigene Gruppe 600.
- **Guthaben**: Punkte auf die eigene App einzahlen, pro Tag wird abgezogen, jederzeit zu 100 % zurückholbar. Bei 16 festen Testern verlässt die App die 16-Tage-Liste automatisch.
- **Strikes**: 1. keine Punkte, 2. −20, 3. Rauswurf mit −50 und weniger Vertrauen. 3 Rauswürfe in 30 Tagen = 7 Tage Sperre.
- **Vertrauenslevel**: hoch = alles 20 % billiger, niedrig = 50 % teurer.
- **Zufall-Knopf**: Apps mit wenigen Testern zuerst, Pro mit Vorsprung, jede 3. Zuteilung an eine Pro-App.
- **Nutzungszugriff**: zählt Tests automatisch, liest nur die Apps auf der eigenen Test-Liste. Vorher gut sichtbare Erklärung.
- **Melden, Blockieren, Wortfilter**, Chats (Gruppe, App, Direkt), Admin-Bereich mit Meldungen, verdächtigen Punkten und Bot-Verdacht.
- **Rangliste** (Monat, Gesamt), Abzeichen, Statistiken, Antwort-Vorlagen für den Antrag auf Produktionszugang.
- **Tägliche Erinnerung** um 18 Uhr, ausschaltbar.
- **Ausgeflogen** (Apps mit Produktionszugang): Beta-Tester suchen, Update-Tests, Schaufenster („App der Woche“). Feedback läuft durch einen Müll-Filter, Punkte gibt es erst, wenn der Entwickler bestätigt.
- **Entdecken**: alle Leute und Apps, Profil- und App-Seiten im Discord-Stil mit Banner, animiertem Hintergrund, Rahmen, Akzentfarbe, Bio und Status. Besondere Effekte gibt es im Punkte-Shop (nur Aussehen).
- **Mithelfen**: Bug-Board mit Screenshots, Store-Umfragen (A/B), Übersetzungs-Tausch, Mentoren, Freunde einladen, Ablehnungs-Wiki, Geräte-Übersicht, Spezialgebiete.
- **Wochen-Challenges** und **Joker** (verhindert einen Strike, alle 30 Tage Serie).
- **Farb-Modi**: Honig (Standard), Wald, Ozean, Beere, Mitternacht, eigene Farbe. Dezentes Bienen-Thema: Gruppen heißen Schwärme, Apps sind Waben.
- Sprachen: Deutsch, Englisch, Österreichisch (experimentell).

Alle Punkte-Werte stehen in `lib/konfig/werte.dart`.

## Demo-Modus

Solange kein Firebase-Projekt eingerichtet ist, läuft alles am Handy: Andere Nutzer, Apps und Gruppen sind erfunden und testen beim Tageswechsel zufällig mit. „Nächster Tag“ auf dem Heute-Tab springt einen Tag weiter, „Demo: als getestet markieren“ ersetzt den Nutzungszugriff.

Admin-Code (Einstellungen): steht in `lib/dienste/daten.dart` (`adminCode`). Mit Firebase wird das durch eine Admin-Rolle am Server ersetzt.

## Noch zu tun

- Firebase-Projekt „TwelveUp“ anlegen und Daten online speichern (Anonymous Auth + Geräte-ID).
- Google Group für TwelveUp anlegen.
- Anti-Cheat in den Firestore-Regeln: Punkte dürfen sich pro Speichern nur um erlaubte Beträge ändern.
- Pro über Google Play Billing.
