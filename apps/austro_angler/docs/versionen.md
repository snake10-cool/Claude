# Versionsplan (aus dem Sortierspiel, Stand 13.12.2026)

1.0 ist die erste öffentliche Version. Alles, was einer späteren Version
zugeordnet ist, bleibt versteckt, bis das Google-Play-Update mit dieser
Version kommt (`appVersion` in lib/services/fern_konfig.dart) – oder der Admin
gibt sie aus der Ferne früher frei. Veröffentlicht wird per „Verwaltete
Veröffentlichung“ in der Play Console am geplanten Tag. Jede Funktion und
wichtige Knöpfe haben einen eigenen Schalter (Admin-Panel → Funktionen und
Versionen), der die Version überstimmt.

Updates kommen immer am **1. eines Monats** (ab 1.1).

| Version | Name | geplant |
|---|---|---|
| 1.0 | – | sobald der geschlossene Test durch ist |
| 1.1 | Gewinner-Update | 1.2.2027 |
| 1.2 | Grenzenlos | 1.3.2027 |
| 1.3 | Datei-Update | 1.4.2027 |
| 1.4 | Petri-Update | 1.5.2027 |
| 1.5 | Gemeinschafts-Update | 1.6.2027 |
| 1.6 | Nachwuchs-Update | 1.7.2027 |

Der Name steht auf der „Was ist neu?“-Seite und im Play-Store-Text.

## Inhalt

**1.0** Google-Karte (Fix „Karte nur weiß“), Glocke, eigene Wettfischen,
Fern-Steuerung, Design Hell/Dunkel, Mehrsprachig (14 Sprachen, alle
Inhaltstexte), Inhalte-Editor, Rangliste nach Punkten, Seltenheit pro
Gewässer, automatische Fang-Prüfung, Flagge pro Fang, Admin: Premium
verschenken, Fangverbot-Alarm, Köder-Tipp des Tages, Marmorierte Forelle,
Grenzgewässer-Hinweis, Rampenlicht im Feed, Konten verwalten, Premium-Abo, öffentliches Premium-Abzeichen ⭐, Fixes.

**1.1 Gewinner-Update** Darf-ich-Check, Favoriten,
Heute-Startseite, Monatsgewinne komplett (Thema/Stufe, Sponsorpreise,
Konfetti, Gewinner-E-Mail, Teilnahmebedingungen; keine Sachpreise),
Urlaubsmodus, cm-Tab pro Art, Profilrahmen/Titel/goldenes Symbol für die
Top 10, Saison-Events mit Abzeichen, Bild Marmorierte
Forelle.

**1.2 Grenzenlos** Bayern (Regeln, Gewässer, Prüfungsfragen), Südtirol und
Trentino (Regeln, Gewässer), Lizenz-Infos pro Land, Land automatisch +
Filter, Zielfisch, Gewicht schätzen, Was-ist-neu-Seite, Beißindex,
Angel-Karriere, Store-Name.

**1.3 Datei-Update** Live-Angeln + Tageslimit, Regeln heute, digitale
Fischerkarte + Lizenz-Erinnerung, Fangbuch-CSV, Fangliste für Vereine
(PDF/CSV), Sammelalbum, Fang-Link, Statistik-Auswertung, Karriere teilen,
Angeltage mit Freunden, 6 neue Sprachen, Gewässer-Tipps von Nutzern, mehr
Urlaubsländer (SI, CZ, HR), Südtirol/Trentino amtlich prüfen, Ortsnamen
DE/IT.

**1.4 Petri-Update** Petri-KI (Chat, Foto-Erkennung, kennt Fänge, App-Sprache,
Gewässer fragen, Kostenbremse, Artenerkennung im Formular), Angelplaner,
Widget, Länge per Foto.

**1.5 Gemeinschafts-Update** Vereins-Konto, Offline-Modus, Pegel- und
Temperatur-Alarm, Tageskarte kaufen (braucht Partner), Live-Wiegeliste,
Umwelt-Meldungen.

**1.6 Nachwuchs-Update** Prüfungstrainer alle Bundesländer, Kinder-Modus.

**Gestrichen** „Premium nur für sich lesbar“ (ersetzt durch öffentliches
Abzeichen), „Premium bis Abo aus“, iOS (kommt, wenn die Apps 3 Monate lang
mindestens 200 €/Monat bringen).

## Weitere Entscheidungen

- **Keine Sachpreise** vorerst: keine Adress-Eingabe, Sponsorpreise nur
  digital (z. B. Rabattcode).
- **Premium** 3,49 €/Monat oder 23,99 €/Jahr (Preise kommen aus Google
  Play). Premium schaltet frei: Darf-ich-Check, Statistik/PDF, unbegrenzt
  Fotos. Gratis: 10 Fänge mit Foto pro Kalendermonat, danach Hinweis mit
  Premium-Angebot (nur wenn der Schalter `premium` an ist; aus = kein Limit).
- **Monatsgewinne**: alle dürfen mitmachen. Top 1–10: mehr Premium, Pokal,
  Profilrahmen und Titel. Platz 11–50: Abzeichen und 1 Woche Premium.
- **Saison-Events** als Standard (solange die Fern-Konfig kein Feld
  `events` hat): Neujahrs-Fang (1.–31.1., jeder Fang), Huchen-Saison
  (1.12.–28.2.), Hecht-Start (Mai), Karpfen-Sommer (Juli/August).

- Admin-Panel zeigt Premium-Nutzer und geschätzte Einnahmen.
- Fremdes (Tageskarte-Partner, Netz-Freigabe für Pegel/OSM) wird als
  vorbereiteter Baustein hinter einem Schalter gebaut.
- Nach den Schaltern: Build für 1.0 zum Testen.
