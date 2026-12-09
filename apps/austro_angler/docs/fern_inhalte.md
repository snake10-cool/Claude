# Ändern ohne App-Update

Zwei Wege, die Austro Angler zwischen zwei Store-Updates aktuell halten:

1. **Fern-Konfiguration** (Firestore `konfig/app`): Inhalte und Werte. Ist eingebaut.
2. **Shorebird** (Code Push): kleine Dart-Code-Änderungen. Unten bewertet, noch nicht eingebaut.

## 1. Fern-Konfiguration

`lib/services/fern_konfig.dart` liest `konfig/app` live. Nur der Admin darf schreiben
(`firestore.rules`), offline gilt der letzte Stand. **Ungültige Einträge werden übersprungen**,
dann gilt der eingebaute Wert, ein Tippfehler stört die App also nie.

Bearbeiten in der App: **Wünsche → Steuerung → Inhalte bearbeiten** (nur Admin).

| Feld | Inhalt | Regeln beim Einlesen |
|---|---|---|
| `aus`, `an` | Funktionen aus/ein | nur Texte |
| `banner` | Hinweis-Banner | `text` nicht leer |
| `gewaesser` | Position/Hinweis je Gewässer-ID | gültige Koordinaten |
| `schonzeiten` | Fisch → Bundesland → Regel | `von` und `bis` nur gemeinsam |
| `texte` | Schlüssel → Text (Liste: `lib/data/texte.dart`) | nur Texte; leer erlaubt |
| `fische` | Fisch-ID → `name`/`familie`/`merkmale`/`lebensraum`/`koeder` | nur diese Felder, nicht leer |
| `faq` | Liste `{thema, frage, antwort, ersetzt?, aus?}` | Frage + Antwort nötig; zum Ausblenden reicht `ersetzt` + `aus: true` |
| `quiz` | Liste `{thema, text, antworten[4], erklaerung, ersetzt?, aus?}` | genau 4 verschiedene Antworten, die erste ist richtig |
| `koeder` | Fisch-ID → 4 Tipps (Frühling … Winter) | genau 4, keiner leer |

`ersetzt` ist der **Originaltext** der eingebauten Frage. Damit wird sie an derselben Stelle
ersetzt oder mit `aus: true` ausgeblendet. Ohne `ersetzt` kommt der Eintrag neu dazu.

**Neuen Bildschirmtext fernsteuerbar machen:** In `lib/data/texte.dart` einen Eintrag
ergänzen und im Bildschirm `fernText('schlüssel')` statt des festen Textes verwenden.
Das braucht einmal ein App-Update, danach ist der Text frei änderbar.

**Weiter nur per Update:** neue Fischarten (Bilder, Regeln je Land), Knoten, Glossar, neue
Bilder, Layout, Logik.

## 2. Shorebird (Code Push)

Shorebird tauscht beim Start den **Dart-Code** gegen einen Patch aus, ohne Store-Update.

**Was geht:** Fehler in Dart beheben, Texte und Logik ändern, kleine Funktionen.
**Was nicht geht:** native Teile (Home-Widget/Kotlin), neue Pakete mit nativem Code,
Berechtigungen, neue Bilder/Assets, `pubspec`-Abhängigkeiten. Dafür braucht es weiter ein Update.

**Google Play:** Laut der Richtlinie „Device and Network Abuse“ darf eine App keinen
ausführbaren Code (dex, JAR, .so) von außerhalb von Google Play laden. **Ausgenommen** ist
Code, der in einer VM oder einem Interpreter mit nur indirektem Zugriff auf Android-APIs läuft.
Shorebird führt Patches im Dart-Interpreter aus und gibt an, regelkonform zu sein. Wichtig ist
trotzdem: Patches nur für Fehlerbehebungen und kleine Änderungen nutzen, nie den Zweck der App
ändern oder etwas einbauen, das bei der Store-Prüfung nicht da war. Patches sind nicht von
Google geprüft, das Risiko trägt die Entwicklerin.

**Was der Einbau bedeuten würde:**
- Shorebird-Konto anlegen, `shorebird init` (legt `shorebird.yaml` mit der App-ID an).
- Releases mit `shorebird release android` bauen statt mit `flutter build appbundle`;
  im CI ein `SHOREBIRD_TOKEN` als GitHub-Secret (nie ins Repo).
- **Patches gehen nur auf Versionen, die mit Shorebird gebaut wurden.** 1.0.0+8 im Play
  Store hat kein Shorebird, sinnvoll ist also der Einstieg mit dem nächsten echten Update (1.1).
- Die Flutter-Version muss eine sein, die Shorebird unterstützt.
- Windows bleibt beim normalen Build.
- Kosten: Es gibt einen Gratis-Plan mit begrenzter Zahl an Patch-Installationen pro Monat,
  bezahlte Pläne darüber. Aktuelle Zahlen: https://shorebird.dev/pricing

**Einschätzung:** Für Austro Angler sinnvoll, aber nicht dringend. Die meisten Korrekturen
(Texte, Schonzeiten, Fischinfos, FAQ, Quiz) gehen jetzt schon über die Fern-Konfiguration.
Shorebird lohnt sich als Notfall-Werkzeug für Code-Fehler nach dem Start in der Produktion.
Empfehlung: mit dem Update 1.1 einführen, wenn das CI sowieso angepasst wird.

Quellen: [Play-Richtlinie Device and Network Abuse](https://support.google.com/googleplay/android-developer/answer/9888379),
[Shorebird FAQ](https://docs.shorebird.dev/code-push/faq/),
[Shorebird Play Store](https://docs.shorebird.dev/code-push/guides/stores/play-store/),
[Shorebird Release](https://docs.shorebird.dev/code-push/release).
