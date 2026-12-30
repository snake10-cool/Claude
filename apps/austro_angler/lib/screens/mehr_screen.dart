import 'package:flutter/material.dart';

import '../main.dart';
import 'album_screen.dart';
import 'ausfluege_screen.dart';
import 'ausruestung_screen.dart';
import 'bestimmung_screen.dart';
import 'checkliste_screen.dart';
import 'darf_ich_screen.dart';
import 'einfuehrung_screen.dart';
import 'zielfisch_screen.dart';
import 'einstellungen_screen.dart';
import 'glossar_screen.dart';
import 'premium_screen.dart';
import 'geschaefte_screen.dart';
import 'heimat_screen.dart';
import 'koeder_screen.dart';
import 'neu_screen.dart';
import 'lizenzen_screen.dart';
import 'offline_screen.dart';
import 'pegel_screen.dart';
import 'umwelt_screen.dart';
import 'fischerkarte_screen.dart';
import 'angelplaner_screen.dart';
import 'karriere_screen.dart';
import 'live_angeln_screen.dart';
import 'petri_screen.dart';
import 'regeln_screen.dart';
import 'quiz_screen.dart';
import 'vereine_screen.dart';
import 'faq_screen.dart';
import 'kalender_screen.dart';
import 'statistik_screen.dart';
import 'knoten_screen.dart';
import 'konto_screen.dart';
import 'lexikon_screen.dart';
import 'pruefung_screen.dart';
import 'wettfischen_screen.dart';
import 'widgets.dart';
import 'wrapped_screen.dart';
import 'wuensche_screen.dart';
import '../services/fern_konfig.dart';
import '../i18n/sprache.dart';

class MehrScreen extends StatelessWidget {
  const MehrScreen({super.key});

  void _oeffnen(BuildContext context, Widget seite) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => seite));

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const T('Austro Angler')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_circle),
              title: Text(tr(konto?.angemeldet == true
                  ? konto!.name ?? 'Mein Konto'
                  : 'Anmelden / Registrieren')),
              subtitle: Text(tr(konto == null
                  ? 'Online-Funktionen kommen bald'
                  : konto.angemeldet
                      ? 'Mein Konto'
                      : 'Fänge teilen und auf allen Geräten speichern')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _oeffnen(context, const KontoScreen()),
            ),
          ),
          const SizedBox(height: 8),
          const BundeslandWahl(),
          const SizedBox(height: 8),
          if (funktionAn('premium'))
          _Eintrag(Icons.workspace_premium_outlined, '⭐ Premium',
              'Was Premium bringt', () => _oeffnen(context,
                  const PremiumScreen())),
          _Eintrag(Icons.settings_outlined, 'Einstellungen',
              'Heimatort, Jungangler-Modus, Countdown',
              () => _oeffnen(context, const EinstellungenScreen())),
          if (funktionAn('darf_ich'))
          _Eintrag(Icons.chat_bubble_outline, 'Darf ich …? ⭐',
              'Frag nach Schonzeit, Brittelmaß und Gewässer', () => _oeffnen(context,
                  const DarfIchScreen())),
          if (funktionAn('ki'))
          _Eintrag(Icons.auto_awesome_outlined, 'Austro AI ✨',
              'KI-Angelguide und Fischerkennung per Foto', () => _oeffnen(context,
                  const PetriScreen())),
          if (funktionAn('wrapped'))
          _Eintrag(Icons.auto_stories_outlined, 'Angel-Wrapped 🎁',
              'Dein Angeljahr als Story – mit Bild zum Teilen', () => _oeffnen(context,
                  const WrappedScreen())),
          if (funktionAn('live_angeln'))
          _Eintrag(Icons.timer_outlined, 'Live-Angeln',
              'Angeltag am Wasser live mitschreiben', () => _oeffnen(context,
                  const LiveAngelnScreen())),
          if (funktionAn('planer'))
          _Eintrag(Icons.date_range_outlined, 'Angelplaner',
              'Bester Angeltag der Woche – für deine Gewässer', () => _oeffnen(context,
                  const AngelplanerScreen())),
          if (funktionAn('regeln'))
          _Eintrag(Icons.rule, 'Regeln heute',
              'Alle Arten: offen oder geschont, mit Brittelmaß', () => _oeffnen(context,
                  const RegelnScreen())),
          if (funktionAn('zielfisch'))
          _Eintrag(Icons.my_location, 'Zielfisch',
              'Ich will Hecht → wo, wann, womit', () => _oeffnen(context,
                  const ZielfischScreen())),
          _Eintrag(Icons.lightbulb_outline, 'Wünsche & Ideen',
              'Was soll die App noch können?', () => _oeffnen(context,
                  const WuenscheScreen())),
          if (funktionAn('was_ist_neu'))
          _Eintrag(Icons.new_releases_outlined, 'Was ist neu?',
              tr('Alle Neuerungen von Update 1.3')
                  .replaceFirst('1.3', fernKonfig.daten.freigegebenBis), () => _oeffnen(context,
                  const NeuScreen())),
          _Eintrag(Icons.waving_hand_outlined, 'Einführung ansehen',
              tr('Die App in 7 Schritten erklärt')
                  .replaceFirst('7', funktionAn('karriere') ? '7' : '6'), () => _oeffnen(context,
                  const EinfuehrungScreen())),
          _Eintrag(Icons.help_outline, 'FAQ – Fragen & Antworten',
              'Alles erklärt: wieso, weshalb, warum', () => _oeffnen(context,
                  const FaqScreen())),
          _Eintrag(Icons.bar_chart, 'Statistik & Abzeichen',
              'Rekorde, Auswertungen, PDF-Export', () => _oeffnen(context,
                  const StatistikScreen())),
          if (funktionAn('karriere'))
          _Eintrag(Icons.military_tech_outlined, 'Angel-Karriere',
              'Level, Ränge und deine Punkte', () => _oeffnen(context,
                  const KarriereScreen())),
          if (funktionAn('album'))
          _Eintrag(Icons.collections_bookmark_outlined, 'Arten-Sammelalbum',
              'Alle Fischarten sammeln – wie viele hast du?', () => _oeffnen(context,
                  const AlbumScreen())),
          if (funktionAn('wettfischen'))
          _Eintrag(Icons.emoji_events_outlined, 'Eigene Wettfischen',
              'Mit Freunden oder Verein – per Code', () => _oeffnen(context,
                  const WettfischenScreen())),
          _Eintrag(Icons.event_available, 'Meine Angeltage ⭐',
              'Ganze Tage erfassen, auch Schneidertage', () => _oeffnen(context,
                  const AusfluegeScreen())),
          _Eintrag(Icons.phishing, 'Köder-Box',
              'Deine Köder mit Foto', () => _oeffnen(context,
                  const KoederScreen())),
          _Eintrag(Icons.handyman_outlined, 'Meine Ausrüstung',
              'Ruten, Rollen, Schnüre', () => _oeffnen(context,
                  const AusruestungScreen())),
          if (funktionAn('fischerkarte'))
          _Eintrag(Icons.qr_code_2, 'Fischerkarte',
              'Deine Karte digital mit QR-Code', () => _oeffnen(context,
                  const FischerkarteScreen())),
          if (funktionAn('lizenz_erinnerung'))
          _Eintrag(Icons.badge, 'Meine Lizenzen',
              'Ablaufdatum und Erinnerung', () => _oeffnen(context,
                  const LizenzenScreen())),
          if (funktionAn('pegel'))
          _Eintrag(Icons.water_drop_outlined, 'Pegel- & Temperatur-Alarm',
              'Meldung bei Hochwasser oder Wunschtemperatur', () => _oeffnen(context,
                  const PegelScreen())),
          if (funktionAn('umwelt'))
          _Eintrag(Icons.eco_outlined, 'Umwelt-Meldung',
              'Fischsterben, Verschmutzung, invasive Art melden', () => _oeffnen(context,
                  const UmweltScreen())),
          if (funktionAn('offline'))
          _Eintrag(Icons.cloud_off, 'Offline-Modus',
              'Was ohne Netz geht, Karte speichern', () => _oeffnen(context,
                  const OfflineScreen())),
          _Eintrag(Icons.home_outlined, 'Mein Heimatort',
              SpeicherScope.of(context).heimat.isEmpty
                  ? 'Selbst wählen – ohne GPS'
                  : SpeicherScope.of(context).heimatName,
              () => _oeffnen(context, const HeimatScreen())),
          _Eintrag(Icons.storefront, 'Angelgeschäfte',
              'Geschäfte mit Adresse und Öffnungszeiten', () => _oeffnen(context,
                  const GeschaefteScreen())),
          _Eintrag(Icons.groups_2, 'Vereine & Verbände',
              'Vereine der Region, Gewässer, Termine', () => _oeffnen(context,
                  const VereineScreen())),
          _Eintrag(Icons.quiz, 'Fisch-Quiz',
              'Erkennst du alle Fische?', () => _oeffnen(context,
                  const FischQuizScreen())),
          _Eintrag(Icons.checklist, 'Ausrüstungs-Checkliste',
              'Nichts vergessen vor dem Losfahren', () => _oeffnen(context,
                  const ChecklisteScreen())),
          _Eintrag(Icons.manage_search, 'Welcher Fisch ist das?',
              'Bestimmungshilfe mit ein paar Fragen', () => _oeffnen(context,
                  const BestimmungScreen())),
          _Eintrag(Icons.set_meal, 'Fischlexikon',
              'Schonzeiten & Brittelmaße', () => _oeffnen(context,
                  const LexikonScreen())),
          _Eintrag(Icons.calendar_month, 'Schonzeit-Kalender',
              'Welcher Fisch ist wann offen?', () => _oeffnen(context,
                  const KalenderScreen())),
          _Eintrag(Icons.menu_book, 'Angel-Wörterbuch',
              'Begriffe einfach erklärt', () => _oeffnen(context,
                  const GlossarScreen())),
          _Eintrag(Icons.school, 'Fischerprüfung üben', 'Übungsfragen',
              () => _oeffnen(context, const PruefungScreen())),
          _Eintrag(Icons.gesture, 'Knoten', 'Die wichtigsten Angelknoten',
              () => _oeffnen(context, const KnotenScreen())),
          _Eintrag(Icons.privacy_tip_outlined, 'Datenschutz',
              'Welche Daten wofür gespeichert werden',
              () => webseiteOeffnen('datenschutz')),
          _Eintrag(Icons.gavel, 'Nutzungsbedingungen & Regeln',
              'Community-Regeln, Premium, Haftung',
              () => webseiteOeffnen('nutzungsbedingungen')),
          _Eintrag(Icons.info_outline, 'Über die App', 'Impressum & Quellen',
              () => showAboutDialog(
                    context: context,
                    applicationName: 'Austro Angler',
                    applicationVersion: '1.0',
                    applicationIcon: Image.asset('assets/icon/app.png',
                        width: 48, height: 48),
                    children: [
                      const T(
                        'Alle Angaben zu Schonzeiten, Brittelmaßen und Preisen '
                        'ohne Gewähr. Es gelten immer die Landesgesetze und '
                        'die Lizenzbedingungen des Reviers.\n\n'
                        'Kartendaten © OpenStreetMap-Mitwirkende. '
                        'Wetter von Open-Meteo.\n\n'
                        'Dein Konto und alle Daten kannst du jederzeit unter '
                        '"Konto" löschen.',
                      ),
                      TextButton(
                        onPressed: () => webseiteOeffnen('impressum'),
                        child: const T('Impressum'),
                      ),
                    ],
                  )),
          const SizedBox(height: 8),
          const HinweisKarte(
            'Angaben ohne Gewähr. Vor dem Fischen immer die Lizenz des Reviers '
            'lesen – dort gelten oft strengere Regeln.',
          ),
        ],
      ),
    );
  }
}

class _Eintrag extends StatelessWidget {
  const _Eintrag(this.icon, this.titel, this.untertitel, this.onTap);

  final IconData icon;
  final String titel;
  final String untertitel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: T(titel),
        subtitle: T(untertitel),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
