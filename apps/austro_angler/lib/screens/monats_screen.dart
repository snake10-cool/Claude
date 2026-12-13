import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/fische.dart';
import '../i18n/sprache.dart';
import '../services/fern_konfig.dart';
import '../main.dart';
import '../services/fang_dienst.dart';
import '../services/monatswertung.dart';
import 'karriere_screen.dart';
import 'profil_screen.dart';
import 'sachpreis_screen.dart';
import 'widgets.dart';

const _monate = ['Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli',
  'August', 'September', 'Oktober', 'November', 'Dezember'];

String _monatName(DateTime m) => '${tr(_monate[m.month - 1])} ${m.year}';

/// Monatswertung: Thema, Gewinne, aktueller Stand und Regeln.
class MonatsScreen extends StatefulWidget {
  const MonatsScreen({super.key});

  @override
  State<MonatsScreen> createState() => _MonatsScreenState();
}

class _MonatsScreenState extends State<MonatsScreen> {
  final _jetzt = DateTime.now();
  late final _monat = DateTime(_jetzt.year, _jetzt.month);
  late final _vormonat = DateTime(_jetzt.year, _jetzt.month - 1);
  late Future<_Daten> _daten = _laden();

  Future<_Daten> _laden() async {
    final r = await Future.wait([
      monatsDienst.thema(_monat),
      monatsDienst.sponsorPreise(_monat),
      fangDienst.rangliste(FangDienst.monatsSchluessel(_monat),
          feld: 'punkte', max: 100),
      monatsDienst.ergebnis(_vormonat, neu: true),
      monatsDienst.sponsorPreise(_vormonat),
    ]);
    final eintraege = r[2] as Map<String, RangEintrag>;
    return _Daten(
      r[0] as Monatsthema,
      r[1] as Map<int, String>,
      MonatsDienst.plaetze(eintraege.values),
      eintraege.values.where((e) => e.punkte > 0).length,
      r[3] as Monatsergebnis?,
      r[4] as Map<int, String>,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final konto = KontoScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const T('Monatsgewinne')),
      body: FutureBuilder<_Daten>(
        future: _daten,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: T('Konnte nicht laden.'));
          }
          final d = snap.data;
          if (d == null) return const Center(child: CircularProgressIndicator());
          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _daten = _laden());
              await _daten;
            },
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Text(d.thema.emoji, style: const TextStyle(fontSize: 48)),
                      Text(_monatName(_monat), style: text.labelLarge),
                      Text(tr(d.thema.titel),
                          style: text.headlineSmall, textAlign: TextAlign.center),
                      const SizedBox(height: 4),
                      Text(tr(d.thema.text), textAlign: TextAlign.center),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
                const Titel('🎁 Gewinne'),
                T(
                  'Die Stufe (🥉 Bronze, 🥈 Silber, 🥇 Gold) wird erst am '
                  'Monatsende festgelegt – je mehr mitmachen und je stärker '
                  'die Fänge, desto mehr gibt es.',
                  style: text.bodySmall,
                ),
                for (var g = 0; g < 4; g++)
                  Card(
                    child: ListTile(
                      title: Text(tr(gruppenNamen[g])),
                      subtitle: Text([
                        _premiumText(g),
                        for (final s in sammelstuecke(
                            const [1, 4, 6, 11][g], d.thema))
                          '${tr(s)} ${d.thema.emoji}',
                        if (d.sponsor[g] case final sp?) '🎁 $sp',
                      ].join('\n')),
                    ),
                  ),
                const SizedBox(height: 8),
                if (d.vorher != null) ...[
                  if (_meinSachpreis(d.vorher!, d.sponsorVorher, konto?.uid)
                      case final preis?)
                    _SachpreisKarte(
                        FangDienst.monatsSchluessel(_vormonat), preis),
                  Titel(trx('🏆 Sieger {}', [_monatName(_vormonat)])),
                  Text(trx('Stufe: {} {}', [d.vorher!.stufe.emoji, tr(d.vorher!.stufe.name)])),
                  for (final s in d.vorher!.sieger.take(10))
                    ListTile(
                      dense: true,
                      leading: Text(_platzText(s.platz)),
                      title: Text(at(s.name)),
                      onTap: () => profilOeffnen(context, s.uid, s.name),
                    ),
                  const SizedBox(height: 8),
                ],
                Titel(trx('📊 Stand {}', [_monatName(_monat)])),
                Text(trx('{} Angler machen mit', [d.teilnehmer]),
                    style: text.bodySmall),
                if (d.plaetze.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: T('Noch niemand hat genug Punkte für einen Gewinnplatz.'),
                  ),
                for (final s in d.plaetze)
                  Card(
                    color: s.uid == konto?.uid
                        ? Theme.of(context).colorScheme.secondaryContainer
                        : null,
                    child: ListTile(
                      leading: Text(_platzText(s.platz),
                          style: const TextStyle(fontSize: 20)),
                      title: Text(at(s.name)),
                      trailing: Text('${s.punkte}', style: text.titleMedium),
                      onTap: () => profilOeffnen(context, s.uid, s.name),
                    ),
                  ),
                const SizedBox(height: 12),
                const Titel('📜 Teilnahme'),
                T(
                  '• Mitmachen kann jeder mit Konto, kostenlos. Es zählen '
                  'öffentlich geteilte Fänge des Monats.\n'
                  '• Punkte: Länge im Vergleich zur Art, Seltenheit, Monat, '
                  'Foto. So ist es fair, egal in welchem Land du fischst.\n'
                  '• Jeder Fang wird automatisch geprüft. Unglaubwürdige Fänge '
                  'zählen nicht. Für Gewinnplätze ist ein Foto nötig.\n'
                  '• Die Top 10 werden vor der Vergabe noch von Hand geprüft. '
                  'Verdächtige Fänge kannst du melden.\n'
                  '• Geschonte, geschützte oder untermaßige Fische zählen nur, '
                  'wenn sie zurückgesetzt wurden.\n'
                  '• Sachpreise: Wir fragen Gewinner nach einer Adresse, nur '
                  'für den Versand. Danach wird sie gelöscht.\n'
                  '• Google ist kein Sponsor und steht in keiner Verbindung '
                  'mit diesem Gewinnspiel.',
                  style: text.bodySmall,
                ),
                if (funktionAn('sachpreis_adresse'))
                  TextButton.icon(
                    icon: const Icon(Icons.article_outlined),
                    label: const T('Teilnahmebedingungen'),
                    onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const TeilnahmeScreen())),
                  ),
                if (konto?.istAdmin ?? false) ...[
                  const SizedBox(height: 16),
                  const Titel('🛠️ Admin'),
                  FilledButton.icon(
                    icon: const Icon(Icons.verified),
                    label: Text('Vormonat prüfen & vergeben (${_monatName(_vormonat)})'),
                    onPressed: d.vorher != null ? null : () => _vergeben(context),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.card_giftcard),
                    label: const Text('Sponsor-Preis für diesen Monat eintragen'),
                    onPressed: () => _sponsor(context),
                  ),
                  if (funktionAn('sachpreis_adresse')) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.local_shipping_outlined),
                      label: const Text('Adressen für Sachpreise'),
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const AdressenAdminScreen())),
                    ),
                  ],
                  if (funktionAn('profilrahmen')) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.workspace_premium),
                      label: Text('Titel-Fischart (${_monatName(_vormonat)})'),
                      onPressed: () => _titelFisch(context),
                    ),
                  ],
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _premiumText(int g) {
    const tage = [
      ['3 Monate', '6 Monate', '1 Jahr'],
      ['1 Monat', '2 Monate', '3 Monate'],
      ['1 Woche', '2 Wochen', '1 Monat'],
      ['–', '3 Tage', '1 Woche'],
    ];
    return trx('⭐ Premium: {} / {} / {} (Bronze/Silber/Gold)',
        [tr(tage[g][0]), tr(tage[g][1]), tr(tage[g][2])]);
  }

  Future<void> _vergeben(BuildContext context) async {
    final eintraege = await fangDienst.rangliste(
        FangDienst.monatsSchluessel(_vormonat),
        feld: 'punkte', max: 100);
    final plaetze = MonatsDienst.plaetze(eintraege.values);
    final teilnehmer = eintraege.values.where((e) => e.punkte > 0).length;
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Top 10 prüfen'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(shrinkWrap: true, children: [
            Text('$teilnehmer Teilnehmer, ${plaetze.length} Gewinnplätze. '
                'Profil antippen, Fotos ansehen. Wer nicht passt: Fang entfernen '
                'und Rangliste neu laden.'),
            for (final s in plaetze.take(10))
              ListTile(
                dense: true,
                leading: Text(_platzText(s.platz)),
                title: Text(at(s.name)),
                trailing: Text('${s.punkte}'),
                onTap: () => profilOeffnen(context, s.uid, s.name),
              ),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Alles ok – vergeben')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final e = await monatsDienst.vergeben(_vormonat, plaetze, teilnehmer);
      if (context.mounted) {
        meldung(context, 'Vergeben: ${e.stufe.emoji} ${e.stufe.name}, ${e.sieger.length} Gewinner');
        setState(() => _daten = _laden());
      }
    } catch (e) {
      if (context.mounted) meldung(context, trx('Fehler: {}', [e]));
    }
  }

  /// Admin: Fischart für den Titel der Top 10 des Vormonats.
  Future<void> _titelFisch(BuildContext context) async {
    var fisch = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Titel-Fischart'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Ergibt z. B. „Hecht-König März“. Ohne Fischart: '
                '„Top 10 März“.'),
            DropdownButton<String>(
              value: fisch,
              isExpanded: true,
              items: [
                const DropdownMenuItem(value: '', child: Text('– keine –')),
                for (final f in fische)
                  DropdownMenuItem(value: f.id, child: Text(f.name)),
              ],
              onChanged: (v) => setDialog(() => fisch = v ?? ''),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const T('Abbrechen')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const T('Speichern')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await monatsDienst.titelFischSetzen(_vormonat, fisch);
    if (context.mounted) meldung(context, 'Gespeichert');
  }

  Future<void> _sponsor(BuildContext context) async {
    var gruppe = 0;
    final feld = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('Sponsor-Preis'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButton<int>(
              value: gruppe,
              isExpanded: true,
              items: [
                for (var g = 0; g < 4; g++)
                  DropdownMenuItem(value: g, child: Text(gruppenNamen[g])),
              ],
              onChanged: (v) => setDialog(() => gruppe = v ?? 0),
            ),
            TextField(
              controller: feld,
              decoration: const InputDecoration(
                  labelText: 'z. B. Gutschein 30 € Angelgeschäft XY'),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const T('Abbrechen')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const T('Speichern')),
          ],
        ),
      ),
    );
    if (ok != true || feld.text.trim().isEmpty) return;
    await monatsDienst.sponsorSetzen(_monat, gruppe, feld.text.trim());
    if (mounted) setState(() => _daten = _laden());
  }
}

String _platzText(int platz) => switch (platz) {
      1 => '🥇',
      2 => '🥈',
      3 => '🥉',
      _ => '$platz.',
    };

class _Daten {
  _Daten(this.thema, this.sponsor, this.plaetze, this.teilnehmer, this.vorher,
      this.sponsorVorher);
  final Map<int, String> sponsorVorher;
  final Monatsthema thema;
  final Map<int, String> sponsor;
  final List<Sieger> plaetze;
  final int teilnehmer;
  final Monatsergebnis? vorher;
}

/// Zeigt einmalig Konfetti, wenn ich im Vormonat gewonnen habe.
Future<void> gewinnFeiern(BuildContext context, String uid) async {
  final jetzt = DateTime.now();
  final vormonat = DateTime(jetzt.year, jetzt.month - 1);
  final schluessel = 'gewinnGefeiert_${FangDienst.monatsSchluessel(vormonat)}';
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(schluessel) ?? false) return;
  final e = await monatsDienst.ergebnis(vormonat);
  final ich = e?.sieger.where((s) => s.uid == uid).firstOrNull;
  if (e == null || ich == null || !context.mounted) return;
  await prefs.setBool(schluessel, true);
  if (!context.mounted) return;
  final thema = await monatsDienst.thema(vormonat);
  final sponsor = await monatsDienst.sponsorPreise(vormonat);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (_) => _GewinnDialog(ich, e.stufe, thema, _monatName(vormonat),
        sachpreis: _meinSachpreis(e, sponsor, uid),
        monatsSchluessel: FangDienst.monatsSchluessel(vormonat)),
  );
}

class _GewinnDialog extends StatefulWidget {
  const _GewinnDialog(this.ich, this.stufe, this.thema, this.monat,
      {this.sachpreis, this.monatsSchluessel = ''});
  final String? sachpreis;
  final String monatsSchluessel;
  final Sieger ich;
  final Stufe stufe;
  final Monatsthema thema;
  final String monat;

  @override
  State<_GewinnDialog> createState() => _GewinnDialogState();
}

class _GewinnDialogState extends State<_GewinnDialog>
    with SingleTickerProviderStateMixin {
  late final _konfetti = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..forward();

  @override
  void dispose() {
    _konfetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tage = premiumTage(widget.ich.platz, widget.stufe);
    return Stack(children: [
      AlertDialog(
        title: Text(trx('🎉 Platz {} im {}!', [widget.ich.platz, widget.monat])),
        content: Text([
          trx('Stufe: {} {}', [widget.stufe.emoji, tr(widget.stufe.name)]),
          if (tage > 0) trx('⭐ {} Tage Premium sind schon gutgeschrieben.', [tage]),
          if (widget.sachpreis case final preis?) '🎁 $preis',
          for (final s in sammelstuecke(widget.ich.platz, widget.thema))
            '${tr(s)} ${widget.thema.emoji}',
        ].join('\n')),
        actions: [
          if (widget.sachpreis case final preis?)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => AdresseScreen(
                        monat: widget.monatsSchluessel, preis: preis)));
              },
              child: const T('🎁 Adresse für Sachpreis'),
            ),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const T('Petri Heil!')),
        ],
      ),
      IgnorePointer(
        child: AnimatedBuilder(
          animation: _konfetti,
          builder: (context, _) => _konfetti.isAnimating
              ? CustomPaint(
                  size: Size.infinite, painter: KonfettiMaler(_konfetti.value))
              : const SizedBox.shrink(),
        ),
      ),
    ]);
  }
}

/// Sachpreis (Sponsor) für meinen Platz – nur mit Schalter
/// „sachpreis_adresse“.
String? _meinSachpreis(
    Monatsergebnis e, Map<int, String> sponsor, String? uid) {
  if (uid == null || !funktionAn('sachpreis_adresse')) return null;
  final ich = e.sieger.where((s) => s.uid == uid).firstOrNull;
  if (ich == null) return null;
  return sponsor[gruppe(ich.platz)];
}

/// Hinweis für Gewinner eines Sachpreises mit Knopf zur Adresse.
class _SachpreisKarte extends StatelessWidget {
  const _SachpreisKarte(this.monat, this.preis);
  final String monat;
  final String preis;

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.tertiaryContainer,
        child: ListTile(
          leading: const Text('🎁', style: TextStyle(fontSize: 28)),
          title: Text(trx('Du hast gewonnen: {}', [preis])),
          subtitle: const T('Adresse für den Versand eingeben'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => AdresseScreen(monat: monat, preis: preis))),
        ),
      );
}
