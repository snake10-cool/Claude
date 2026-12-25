import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../services/abo.dart';
import '../services/nutzungs_limit.dart';
import 'widgets.dart';
import '../services/fern_konfig.dart';
import '../i18n/sprache.dart';

/// Ob ⭐-Funktionen gerade frei sind (vor dem Start für alle, und solange
/// der Schalter `premium` aus ist).
bool hatPremium(BuildContext context) =>
    !premiumPflicht ||
    !funktionAn('premium') ||
    aboDienst.aktiv ||
    (KontoScope.of(context)?.istPremium ?? false);

/// Hinweis, dass eine Gratis-Grenze erreicht ist – mit Weg zu Premium.
Future<void> gratisGrenzeDialog(
    BuildContext context, String titel, String text) async {
  final premium = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: T(titel),
      content: Text(text),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const T('Später')),
        FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const T('⭐ Premium ansehen')),
      ],
    ),
  );
  if (premium == true && context.mounted) {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PremiumScreen()));
  }
}

/// Gratis-Grenze prüfen und die Nutzung mitzählen (nur mit Schalter
/// `premium` und ohne Premium). Gibt false zurück und zeigt
/// [gratisGrenzeDialog], wenn die Grenze erreicht ist.
Future<bool> gratisNutzen(
  BuildContext context, {
  required String schluessel,
  required bool Function(List<DateTime> nutzungen, DateTime jetzt) erlaubt,
  required String titel,
  required String text,
}) async {
  if (!funktionAn('premium') || hatPremium(context)) return true;
  final speicher = SpeicherScope.of(context);
  final jetzt = DateTime.now();
  if (erlaubt(speicher.nutzungen(schluessel), jetzt)) {
    await speicher.nutzungMerken(schluessel, jetzt);
    return true;
  }
  if (context.mounted) await gratisGrenzeDialog(context, titel, text);
  return false;
}

/// KI-Fotoerkennung: gratis [gratisKiFotoProMonat]× pro Monat.
Future<bool> kiFotoGratis(BuildContext context) => gratisNutzen(context,
    schluessel: 'kiFotoNutzungen',
    erlaubt: (n, j) => kiFotoErlaubt(
        nutzungen: n, jetzt: j, premiumSchalter: true, premium: false),
    titel: '📷 KI-Grenze erreicht',
    text: trx('Gratis erkennt Austro AI {}× pro Monat eine Fischart auf dem '
        'Foto. Mit Premium unbegrenzt.', [gratisKiFotoProMonat]));

/// KI-Gewässerberater: gratis [gratisKiBeraterProWoche]× pro Woche.
Future<bool> kiBeraterGratis(BuildContext context) => gratisNutzen(context,
    schluessel: 'kiBeraterNutzungen',
    erlaubt: (n, j) => kiBeraterErlaubt(
        nutzungen: n, jetzt: j, premiumSchalter: true, premium: false),
    titel: '🤖 KI-Grenze erreicht',
    text: trx('Gratis kannst du Austro AI {}× pro Woche zu einem Gewässer '
        'fragen. Mit Premium unbegrenzt – ab Montag geht es gratis weiter.',
        [gratisKiBeraterProWoche]));

/// Zeigt [kind] mit Premium – sonst einen Hinweis zum Freischalten.
class PremiumSperre extends StatelessWidget {
  const PremiumSperre({super.key, required this.titel, required this.kind});

  final String titel;
  final Widget kind;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: aboDienst,
      builder: (context, _) {
        if (hatPremium(context)) return kind;
        return Card(
          child: ListTile(
            leading: const Text('⭐', style: TextStyle(fontSize: 26)),
            title: T(titel),
            subtitle: const T('Premium-Funktion – 7 Tage gratis testen'),
            trailing: const Icon(Icons.lock_outline),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PremiumScreen())),
          ),
        );
      },
    );
  }
}

const _vorteile = [
  ('🤔', 'Darf-ich-Check: Schonzeit und Brittelmaß sofort'),
  ('📸', 'Unbegrenzt Fotos zu deinen Fängen'),
  ('🎣', 'Beißzeit für die nächsten Tage'),
  ('📊', 'Statistik mit Wetter-, Köder- und Uhrzeit-Auswertung'),
  ('📈', 'Wasserführungs-Verlauf der letzten 14 Tage'),
  ('⏰', 'Schonzeit-Wecker ohne Limit'),
  ('📄', 'Fangbuch und Revier-Fangstatistik als PDF'),
  ('🎁', 'Dein Angeljahr – Jahresrückblick'),
  ('🎓', 'Prüfungsmodus mit Zeitlimit'),
  ('🏅', 'Besondere Abzeichen'),
];

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  @override
  void initState() {
    super.initState();
    aboDienst.starten();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final konto = KontoScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const T('⭐ Premium')),
      body: ListenableBuilder(
        listenable: aboDienst,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            T('Austro Angler Premium', style: text.headlineSmall),
            const SizedBox(height: 4),
            const T('Alles, was du zum legalen Fischen brauchst, und die '
                'ganze Community bleiben gratis. Premium gibt dir Extras – '
                'und hilft, die App weiterzuentwickeln.'),
            const SizedBox(height: 12),
            for (final (icon, t) in _vorteile)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: T(icon, style: const TextStyle(fontSize: 22)),
                title: T(t),
              ),
            const SizedBox(height: 12),
            if (!premiumPflicht)
              HinweisKarte(fernText('premium.hinweis'),
                  icon: Icons.celebration_outlined),
            if (aboDienst.aktiv || (konto?.istPremium ?? false))
              const HinweisKarte('Du hast Premium. Danke! 💚',
                  icon: Icons.verified)
            else if (AboDienst.unterstuetzt && aboDienst.produkte.isNotEmpty)
              for (final p in aboDienst.produkte)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FilledButton(
                    onPressed: aboDienst.laedt ? null : () => aboDienst.kaufen(p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        '${p.id == aboJahr ? 'Jahres-Abo' : 'Monats-Abo'}: '
                        '${_preisZeile(p)}',
                      ),
                    ),
                  ),
                )
            else if (premiumPflicht)
              Text(
                tr(AboDienst.unterstuetzt
                    ? 'Abos sind gerade nicht verfügbar. Bitte später nochmal '
                        'versuchen.'
                    : 'Premium kannst du in der Handy-App über Google Play '
                        'abschließen.'),
                style: text.bodySmall,
              ),
            if (aboDienst.fehler != null)
              Text(tr(aboDienst.fehler!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            if (AboDienst.unterstuetzt && aboDienst.verfuegbar)
              TextButton(
                onPressed: aboDienst.wiederherstellen,
                child: const T('Käufe wiederherstellen'),
              ),
            const SizedBox(height: 8),
            T(
              'Das Abo läuft über Google Play und verlängert sich automatisch. '
              'Kündigen kannst du jederzeit in Google Play unter "Abos". '
              'Den Monats-Challenge-Gewinn (1 Monat Premium) vergibt das Team.',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// „7 Tage gratis, dann 3,14 €, danach 3,49 €“ – der volle Preis steht immer da.
String _preisZeile(ProductDetails p) {
  final start = aboStartpreis(p);
  final preis = start == null
      ? aboPreis(p)
      : trx('{}, danach {}', [start, aboPreis(p)]);
  return hatGratisTest(p) ? trx('7 Tage gratis, dann {}', [preis]) : preis;
}
