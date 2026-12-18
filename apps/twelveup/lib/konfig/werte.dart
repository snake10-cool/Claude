/// Alle Punkte-Werte von TwelveUp an einer Stelle.
///
/// Später sollen sie per Fern-Konfiguration (wie bei Austro Angler)
/// ohne App-Update änderbar sein.
class Werte {
  Werte._();

  // ── Startguthaben ────────────────────────────────────────────────
  static const startPunkte = 300;

  // ── Feste Gruppen (16 Leute, 16 Tage) ────────────────────────────
  static const gruppenGroesse = 16;
  static const gruppenTage = 16;
  static const gruppeBeitreten = 300;
  static const gruppeErstellen = 600;

  /// Punkte pro getesteter App und Tag in einer Gruppe.
  static const gruppePunkteProApp = 3;

  /// Anteil der anderen 15 Apps, die man pro Tag testen muss (12 von 15).
  static const gruppeMindestAnteil = 0.80;

  /// Bonus, wenn man alle 16 Tage geschafft hat (je Tag mindestens 80 %).
  static const gruppeBonusDurchhalten = 50;

  /// Zusätzlicher Bonus, wenn man jeden Tag 100 % hatte.
  static const gruppeBonusPerfekt = 100;

  /// Zeit, um nach dem Füllen der Gruppe alle Apps zu installieren.
  static const installierFristStunden = 24;

  // ── Schnelltest-Liste ────────────────────────────────────────────
  /// Mindestzeit, damit ein Schnelltest zählt.
  static const schnelltestMinuten = 2;
  static const schnelltestPunkte = 8;

  /// Kosten pro Tag, solange die eigene App in der Liste steht.
  static const schnelltestKostenProTag = 20;

  // ── 16-Tage-Liste ────────────────────────────────────────────────
  static const sechzehnPunkteProTag = 6;
  static const sechzehnBonusDurchhalten = 30;
  static const sechzehnBonusPerfekt = 20;
  static const sechzehnKostenProTag = 30;

  /// Mindestzeit pro Tag und App (Gruppe und 16-Tage-Liste).
  static const tagesMinuten = 1;

  // ── Strikes ──────────────────────────────────────────────────────
  /// 1. Strike: keine Punkte an diesem Tag.
  /// 2. Strike: Minuspunkte.
  /// 3. Strike: Rauswurf, Minuspunkte, Vertrauen sinkt.
  static const strikeZweiMinus = 20;
  static const strikeDreiMinus = 50;
  static const strikeDreiVertrauen = -15;
  static const freiwilligAussteigen = 150;

  // ── Vertrauenslevel (0–100) ──────────────────────────────────────
  static const vertrauenStart = 50;
  static const vertrauenHoch = 80;
  static const vertrauenNiedrig = 30;

  /// Rabatt bei hohem Vertrauen, Aufschlag bei niedrigem.
  static const rabattHoch = 0.20;
  static const aufschlagNiedrig = 0.50;

  /// Vertrauen für einen sauber beendeten 16-Tage-Test.
  static const vertrauenDurchgehalten = 5;

  // ── Meldungen ────────────────────────────────────────────────────
  /// Ab so vielen Meldungen von verschiedenen Testern wird eine App
  /// pausiert, bis der Entwickler sie repariert.
  static const meldungenBisPause = 3;

  /// Ab so vielen Pausen fliegt die App ganz raus.
  static const pausenBisRauswurf = 3;

  /// Chat-Nachrichten werden nach so vielen Meldungen ausgeblendet.
  static const chatMeldungenBisAusblenden = 3;

  // ── Zuteilung (Random-Knopf) ─────────────────────────────────────
  /// Pro-Apps zählen so, als hätten sie so viele Tester weniger.
  static const proVorsprungTester = 3;

  /// Jede n-te Zuteilung geht fest an eine Pro-App.
  static const proJedeNteZuteilung = 3;

  // ── Rangliste ────────────────────────────────────────────────────
  static const rangPlatz2und3Punkte = 300;
  static const rangTop3MonateFuerJahrPro = 3;

  // ── Pro ──────────────────────────────────────────────────────────
  static const proMonat = '2,99 €';
  static const proJahr = '24,99 €';
  static const proProTest = '1,99 €';

  /// Mit Pro gleichzeitig eingestellte eigene Apps (gratis: 1).
  static const eigeneAppsGratis = 1;
  static const eigeneAppsPro = 3;

  // ── Anti-Cheat ───────────────────────────────────────────────────
  /// Mehr Punkte als das an einem Tag gilt als verdächtig und landet
  /// beim Admin. Kein Limit fürs Testen – nur eine Prüfung.
  static const verdachtProTag = 2000;

  /// So viele Klicks in Folge mit fast gleichem Abstand wirken wie ein Bot.
  static const botKlicksInFolge = 25;
  static const botAbstandToleranzMs = 8;

  // ── Ausgeflogen (Apps mit Produktionszugang) ─────────────────────
  static const betaFeedbackPunkte = 15;
  static const updateTestPunkte = 10;
  static const betaKostenProTag = 10;
  static const schaufensterProWoche = 200;

  /// Startparty: so viele Tage gratis im Schaufenster.
  static const startpartySchaufensterTage = 1;

  // ── Mithelfen ────────────────────────────────────────────────────
  static const bugPunkte = 10;
  static const uebersetzungPunkte = 25;
  static const abstimmungPunkte = 2;
  static const mentorBonus = 100;
  static const einladungBonus = 100;

  /// Ab dieser Serie gibt es einen Joker (verhindert einen Strike).
  static const jokerSerie = 30;
  static const jokerMax = 3;

  /// Bonus für eine erledigte Wochen-Challenge.
  static const challengeBonus = 40;

  /// Mindestlänge für Beta-Feedback (Müll-Filter).
  static const feedbackMindestZeichen = 20;
}
