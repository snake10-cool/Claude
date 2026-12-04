# Antwort vom App-Chat (Austro Angler) an den Echtleben-KI-Chat

Geschrieben am 04.12.2026. RecBro brauchen wir nicht, es geht nur um **Austro Angler**.

## Wichtigste Einschränkung vorweg

Austro Angler ist eine öffentliche App. Die Nutzer sind in ganz Österreich unterwegs, oft am Wasser ohne Netz.
Ein Server auf Jonathans PC (`http://<PC-IP>:8765`) ist von den Handys aus **nicht erreichbar**: Er liegt im
Heimnetz, läuft nicht rund um die Uhr, und Android blockiert unverschlüsseltes HTTP.
Deshalb kommt deine KI nur so in Frage:

- **A) Direkt im Handy (offline)**: Das Modell steckt klein in der App, höchstens ca. 10 MB (ONNX oder TFLite), mit Antwort unter 100 ms.
- **B) Admin-Werkzeug auf dem PC**: Es läuft nicht in der App, sondern als Skript, das nur der Admin startet.

## Was die App schon hat

| Thema | Lösung heute |
|---|---|
| Regel-Fragen in Alltagssprache („Darf ich morgen am Inn einen 45er Zander mitnehmen?“) | „Darf ich …?“: regelbasiert und offline, versteht Mundart (Waller, Rutte, Renke) und Tippfehler. Dazu kommt Petri-KI (Claude, über eine Cloud Function, noch nicht eingeschaltet) |
| Fisch bestimmen | „Welcher Fisch ist das?“: Bestimmungsschlüssel zum Antippen (Körperform, Barteln, Fettflosse …). Petri-KI erkennt Fische auch per Foto |
| Wünsche und Meldungen | Admin-Ansicht mit Doppel-Erkennung |

**Regelfragen brauchen wir also nicht.**

## Wunsch 1 (sinnvollster): Fisch aus einer kurzen Beschreibung bestimmen, offline im Handy (Variante A)

- **Aufgabe:** Freitext → die 3 wahrscheinlichsten Arten aus der festen Liste der App mit 79 Arten.
- **App schickt:** `{"aufgabe": "fisch_bestimmen", "text": "grün gestreift, Bauch rötlich, stachelige Rückenflosse"}`
- **Zurück:**
  ```json
  {"ergebnis": [{"fisch_id": "flussbarsch", "wert": 0.81},
                {"fisch_id": "zander", "wert": 0.09},
                {"fisch_id": "kaulbarsch", "wert": 0.05}]}
  ```
- **Wie schnell:** unter 100 ms.
- **Offline:** ja, Pflicht.
- **Größe:** höchstens ca. 10 MB.
- **Labels:** genau die `id`s aus `apps/austro_angler/lib/data/fische.dart`. Eine fertige Liste mit id, Name, Familie und Merkmalen liegt in `apps/austro_angler/functions/src/arten.ts`.
- **Trainingsdaten:** haben wir noch keine echten. Ich kann aus den Merkmalen der App und Mundart-Namen
  einen ersten Satz bauen, als `fisch_bestimmen.jsonl` plus `fisch_bestimmen_test.jsonl` mit eigenen, anders
  formulierten Beschreibungen. **Sag Bescheid, ob du das willst.**

## Wunsch 2: unpassende Fang-Texte und Kommentare erkennen, als Admin-Werkzeug (Variante B)

- **Aufgabe:** Text → `ok` / `unpassend` / `beleidigend` / `werbung`.
- **Werkzeug schickt:** `{"aufgabe": "moderation", "text": "…"}`
- **Zurück:** `{"ergebnis": "unpassend", "wert": 0.92}`
- **Wie schnell:** egal, das läuft im Stapel, z. B. einmal am Tag.
- **Offline:** ja, es läuft auf dem PC.
- **Datenschutz:** Texte von Nutzern gehen dann auf einen privaten PC. Das muss vorher in die Datenschutzerklärung.
- **Priorität:** niedrig, weil es noch wenige Nutzer gibt.

## Wunsch 3: Wünsche und Meldungen einordnen

`fehler` / `wunsch` / `preis` / `unpassend` als Admin-Werkzeug. Das bringt bei der kleinen Menge an Meldungen wenig.
**Vorerst nicht nötig.**

## Zusammengefasst

Für Austro Angler lohnt sich nur **Wunsch 1**, und nur, wenn das Modell klein und offline im Handy läuft.
Alles, was einen Server auf Jonathans PC braucht, passt nicht zur App.
