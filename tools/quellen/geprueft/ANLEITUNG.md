# Gewässer prüfen – Regeln für das grüne Häkchen

Ein Gewässer bekommt ✅ nur, wenn **alles** belegt ist:

1. **Bewirtschafter oder Lizenzstelle**: Wer verkauft die Angelkarten, wo?
2. **Fischarten** laut Quelle für genau dieses Gewässer (nicht „typisch“).
3. **Preise**, wenn öffentlich. Sonst `preise: []` und in `hinweis` sagen,
   dass keine öffentlichen Preise gefunden wurden bzw. keine Gastkarten.
4. **Richtiges Gewässer**: Die Quelle nennt Gemeinde/Ort, und der passt zum
   OSM-Eintrag. Gleichnamige Gewässer nie verwechseln. Bei Flüssen muss die
   beschriebene Strecke im Bezirk des Eintrags liegen (`abschnitt` ausfüllen).
5. Eine **Seite, die wirklich gelesen wurde**, als `url`.

Nichts raten, nichts aus dem Gedächtnis. Fehlt etwas: `status: "offen"`.
Lieber 20 sichere als 200 geratene.

## Datei: `<paket>.json` (Liste)

```json
{
  "osm_id": "w123", "name": "Attersee", "bezirk": "Vöcklabruck",
  "status": "geprueft",
  "fischarten": ["hecht"],
  "preise": [{"art": "Tageskarte", "euro": 22}],
  "kartenverkauf": "Verkaufsstelle mit Ort",
  "bewirtschafter": "Verein/Verband",
  "abschnitt": "", "hinweis": "",
  "beschreibung": "1–2 eigene Sätze",
  "url": "https://…", "quelle": "lfvooe.at", "stand": "2026",
  "beleg_ort": "Was die Quelle zur Lage sagt, passend zu welcher Gemeinde"
}
```

- `osm_id` genau aus der Kandidatenliste. Gibt es das Gewässer dort nicht:
  `osm_id: null` und `lat`/`lon` nur, wenn eine Quelle die Koordinaten nennt
  (Quelle in `beleg_ort`), sonst `status: "offen"`.
- `fischarten`: nur IDs aus `fisch_ids.txt`.
- `stand`: Jahr der Angabe auf der Seite; ohne Datum `abgerufen 12/2026`. Alte Preise (vor 2025) weglassen.
- Texte selbst formulieren, nicht abschreiben. Keine Privatpersonen: keine
  Namen, privaten Telefonnummern oder Mailadressen, nur Geschäfte und Vereine.
- Die genaue Lage prüft danach `tools/gewaesser_pruefen.py` gegen die
  OSM-Geometrie.
