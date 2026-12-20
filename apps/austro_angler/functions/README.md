# Austro AI – Cloud Functions `petri` und `austroAiAdmin`

Die KI der App heißt **Austro AI**. Sie läuft über Firebase Cloud Functions:

- **Chat** – KI-Angelguide, locker und österreichisch („Petri Heil!“), passt sich aber an (Du/Sie, Dialekt, Sprache des Nutzers)
- **Foto-Bestimmung** – erkennt die Fischart auf einem Foto. Das Modell wählt nur aus der Artenliste der App, Schonzeit und Brittelmaß ergänzt die App selbst
- **Austro AI (Admin)** – Chat im Admin-Panel (Wünsche → Admin), der alle Daten kennt

Das Modell ist **Claude Haiku 5.5** von Anthropic, aufgerufen über **Google Cloud Vertex AI** in der EU (Multi-Region `eu`). Abgerechnet wird über die normale Google-Cloud-Rechnung des Firebase-Projekts. Es gibt **keinen Anthropic-API-Schlüssel**: Die Function meldet sich mit ihrem Dienstkonto bei Google Cloud an.

Nur angemeldete Nutzer kommen durch, mit einem Tageslimit pro Nutzer. Solange die Funktion nicht eingerichtet ist, bleibt alles unsichtbar. Der Fern-Schalter `ki` ist standardmäßig **aus**.

## Was Austro AI weiß

**Normale Nutzer** – nur, was sie in der App auch selbst herausfinden können:

- Regeln, Schonzeiten und Brittelmaße ihres Bundeslands
- ihr **eigenes** Fangbuch (schickt die App mit)
- Wetter und Beißindex am Heimatort (schickt die App mit)
- eine **anonyme Zusammenfassung** der öffentlichen Fänge anderer im Bundesland, letzte 30 Tage (liest die Function): Arten mit Anzahl und Länge, Köder und Gewässer nur, wenn sie von mindestens zwei verschiedenen Anglern kommen. Keine Namen, keine privaten Fänge, keine Koordinaten

**Admin** (`austroAiAdmin`): Nur das Konto mit der Admin-E-Mail (bestätigt), gleiche Prüfung wie bei `kontoAdmin`. Die Function liest mit dem Admin SDK alle Konten (mit E-Mail), Profile, öffentliche und private Fänge, Meldungen, Umwelt-Meldungen, Wünsche, Premium, Abos und Sperren und gibt sie dem Modell als Text. **Nur Lesen**: Das Modell bekommt keine Werkzeuge und kann nichts ändern oder löschen.

## Einrichten (einmalig)

1. **Firebase-Tarif Blaze**: Cloud Functions brauchen den Blaze-Tarif (mit Gratis-Kontingent). Firebase-Konsole → ⚙️ → Nutzung und Abrechnung. Am besten gleich einen **Budget-Alarm** setzen, z. B. 10 €.
2. **Vertex AI API aktivieren**: Google Cloud Console (console.cloud.google.com), Projekt `austro-angler-202495bd` wählen → „APIs & Dienste“ → „Vertex AI API“ → **Aktivieren**.
3. **Claude Haiku 5.5 freischalten**: Vertex AI → **Model Garden** → nach „Claude Haiku 5.5“ suchen → **Aktivieren** (Nutzungsbedingungen von Anthropic bestätigen).
4. **Rolle für das Dienstkonto**: „IAM und Verwaltung“ → IAM → das Dienstkonto der Functions (meist `<Projektnummer>-compute@developer.gserviceaccount.com`) → Bearbeiten → Rolle **„Vertex AI User“** (`roles/aiplatform.user`) hinzufügen.
5. **Hochladen** (im Ordner `apps/austro_angler`):
   ```
   cd functions && npm ci && npm test && cd ..
   firebase deploy --only functions:petri,functions:austroAiAdmin,hosting
   ```
   `hosting` lädt die geänderte Datenschutzerklärung mit hoch.
6. **Einschalten**: In der App als Admin unter Wünsche → Fern-Steuerung „Austro AI“ einschalten. Das schreibt `an: ["ki"]` in `konfig/app`. Ausschalten geht genauso, sofort und ohne Update.

Ein altes Secret `ANTHROPIC_API_KEY` wird nicht mehr gebraucht und kann gelöscht werden: `firebase functions:secrets:destroy ANTHROPIC_API_KEY`.

Fehlt einer der Schritte 2–4, antwortet die Function mit „nicht eingerichtet“ (im Log: „Vertex AI nicht eingerichtet“).

## Modell, Region, Limit und Kosten

Standard ist `claude-haiku-5-5` – schnell und sehr günstig. Grob geschätzt (Listenpreis bei Anthropic 0,10 $ / 0,50 $ pro Million Token Ein-/Ausgabe; auf Vertex AI gilt Googles Preisliste, siehe cloud.google.com/vertex-ai/generative-ai/pricing):

| Anfrage | ungefähre Kosten |
|---|---|
| Chat-Frage | etwa 0,1 Cent |
| Foto-Bestimmung | etwa 0,1 Cent |
| Admin-Frage | etwa 0,5–2 Cent (je nach Datenmenge) |

Umstellen ohne Code-Änderung über die Datei `functions/.env`:

```
KI_MODELL=claude-haiku-5-5
KI_REGION=eu
KI_LIMIT_TAG=20
KI_LIMIT_GESAMT=1000
```

- `KI_MODELL`: z. B. `claude-sonnet-5-5` für schwierigere Fragen (teurer; muss im Model Garden ebenfalls aktiviert sein)
- `KI_REGION`: `eu` (Standard, Verarbeitung in der EU), `global` oder `us`
- `KI_LIMIT_GESAMT` ist die Kostenbremse: höchstens so viele Anfragen gibt es pro Tag für alle Nutzer zusammen. Ist sie erreicht, sagt Austro AI „ausgelastet“

Die Gratis-Grenzen in der App (Foto 5× pro Monat, Gewässerberater 3× pro Woche) bleiben.

Lehnt Claude eine Anfrage ab (Sicherheitsfilter, `stop_reason: "refusal"`), bekommt der Nutzer eine freundliche Antwort, und die Anfrage zählt trotzdem. Einen automatischen Ersatz-Fallback gibt es für Haiku 5.5 und auf Vertex AI nicht.

## Technik

- `src/index.ts`: HTTP-Functions (Region `europe-west3`, Frankfurt). `petri` prüft das Firebase-ID-Token, zählt das Tageslimit in `ki_nutzung/{uid}` und für alle zusammen in `ki_nutzung/_gesamt` (nur der Server schreibt dort) und ruft Claude über `@anthropic-ai/vertex-sdk` auf. `austroAiAdmin` prüft den Admin und liest die Daten
- `src/petri.ts`: Prompts, JSON-Schema für die Foto-Antwort, Eingabeprüfung und die anonyme Zusammenfassung öffentlicher Fänge
- `src/admin_ki.ts`: Prompt und Datenaufbereitung für den Admin-Chat
- `src/arten.ts`: Artenliste, automatisch erzeugt mit `dart run tool/arten_export.dart`. Nach Änderungen an `lib/data/fische.dart` neu erzeugen
- Tests ohne Netz und ohne Kosten: `npm test`

# Gewinner-E-Mail – Cloud Function `gewinnerMail`

Wenn du als Admin einen Monat vergibst (Monatswertung → Vergeben), bekommt jeder Sieger eine E-Mail an die Adresse seines Kontos: Platz, Punkte und den Hinweis, dass der Gewinn in der App gutgeschrieben ist. Danach markiert die Funktion den Monat mit `mailGesendet`, damit niemand eine zweite Mail bekommt.

Der Versand läuft über SMTP, standardmäßig über GMX (`mail.gmx.net`, Port 587).

## Einrichten (einmalig, im Ordner `apps/austro_angler`)

1. **SMTP bei GMX freischalten**: GMX-Webmail → Einstellungen → POP3/IMAP → „Senden und Empfangen via externes Programm“ erlauben.
2. **Absender eintragen**: Lege die Datei `functions/.env` an und schreib diese Zeile hinein: `MAIL_ABSENDER=<App-Postfach>`. Die Datei kommt nicht ins Repo.
3. **Passwort als Secret speichern**:
   ```
   firebase functions:secrets:set SMTP_PASSWORT
   ```
4. **Hochladen**:
   ```
   cd functions && npm ci && npm test && cd ..
   firebase deploy --only functions:gewinnerMail,hosting
   ```
   `hosting` lädt gleichzeitig die Webseiten hoch, also Datenschutz, Impressum und Konto löschen.

Ein anderer Mail-Dienst geht genauso: Trag in `.env` `SMTP_HOST` und `SMTP_PORT` ein.

## Konten verwalten – Cloud Function `kontoAdmin`

Damit zeigt „Admin-Panel → Konten verwalten“ auch E-Mail-Adressen und die
letzte Anmeldung, und „Konto löschen“ funktioniert. Sperren, Premium,
Name zurücksetzen und Fänge bearbeiten gehen schon ohne die Function,
brauchen aber die neuen Firestore-Regeln.

```bash
cd functions && npm ci && npm test && cd ..
firebase deploy --only functions:kontoAdmin,firestore:rules
```

Nur das Konto mit der Admin-E-Mail (bestätigt) darf die Function aufrufen.
