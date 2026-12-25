import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../services/fang_dienst.dart';
import '../services/konto.dart';
import 'profil_screen.dart';
import 'vereine_screen.dart';
import 'widgets.dart';
import '../i18n/sprache.dart';

class KontoScreen extends StatelessWidget {
  const KontoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const T('Konto')),
      body: konto == null
          ? const Padding(
              padding: EdgeInsets.all(16),
              child: HinweisKarte(
                'Die Online-Funktionen (Konto, Community) sind in dieser '
                'Version noch nicht eingerichtet.',
              ),
            )
          : konto.angemeldet
              ? _Profil(konto)
              : const AnmeldeFormular(),
    );
  }
}

/// Läuft gerade ein Hochladen? (gegen doppeltes Tippen)
bool _laedtHoch = false;

class _Profil extends StatelessWidget {
  const _Profil(this.konto);

  final Konto konto;

  Future<void> _hochladen(BuildContext context) async {
    if (_laedtHoch) return;
    _laedtHoch = true;
    final speicher = SpeicherScope.of(context);
    var anzahl = 0;
    meldung(context, 'Fänge werden hochgeladen …');
    try {
      // Mit der lokalen ID hochladen und danach lokal entfernen: Ein
      // zweiter Versuch überschreibt dann nur, statt doppelt anzulegen.
      for (final f in [...speicher.faenge]) {
        await fangDienst.speichern(
          f.kopie(
            uid: konto.uid,
            nutzerName: konto.name ?? '',
            oeffentlich: false,
          ),
          neueId: f.id,
        );
        await speicher.fangLoeschen(f.id);
        anzahl++;
      }
      if (context.mounted) {
        meldung(context, trx('{} Fänge hochgeladen (privat).', [anzahl]));
      }
    } catch (_) {
      if (context.mounted) {
        meldung(context,
            trx('Hochladen abgebrochen ({} geschafft). Bitte nochmal tippen.', [anzahl]));
      }
    } finally {
      _laedtHoch = false;
    }
  }

  Future<void> _loeschen(BuildContext context) async {
    final passwort = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Konto löschen?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const T('Alle deine Fänge, Fotos und dein Name werden '
                'endgültig gelöscht. Das kann man nicht rückgängig machen.'),
            const SizedBox(height: 12),
            TextField(
              controller: passwort,
              obscureText: true,
              decoration: InputDecoration(labelText: tr('Passwort')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const T('Abbrechen'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const T('Endgültig löschen'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await konto.kontoLoeschen(passwort.text);
      if (context.mounted) {
        meldung(context, 'Dein Konto wurde gelöscht.');
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (e) {
      if (context.mounted) meldung(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final lokal = SpeicherScope.of(context).faenge.length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Icon(Icons.account_circle, size: 72),
        const SizedBox(height: 8),
        Text(
          tr(at(konto.name ?? '…')),
          style: Theme.of(context).textTheme.headlineSmall,
          textAlign: TextAlign.center,
        ),
        Text(tr(konto.nutzer?.email ?? ''), textAlign: TextAlign.center),
        if (konto.istPremium)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: Chip(
                avatar: const Text('⭐'),
                label: Text(konto.premiumBis!.year >= 2100
                    ? tr('Premium lebenslang')
                    : trx('Premium bis {}', [datumText(konto.premiumBis!)])),
              ),
            ),
          ),
        if (konto.uid case final uid?)
          StreamBuilder(
            stream: FirebaseFirestore.instance.doc('gesperrt/$uid').snapshots(),
            builder: (context, g) => g.data?.exists == true
                ? const HinweisKarte(
                    'Dein Konto wurde gesperrt. Du kannst nichts mehr posten '
                    'oder kommentieren. Bei Fragen schreib uns unter Wünsche.',
                    icon: Icons.block)
                : const SizedBox.shrink(),
          ),
        if (konto.istAdmin)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Center(
              child: Chip(
                avatar: Icon(Icons.admin_panel_settings, size: 18),
                label: T('Administrator'),
              ),
            ),
          ),
        const SizedBox(height: 24),
        if (!konto.emailBestaetigt)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const T('📧 Bitte bestätige deine E-Mail-Adresse. Wir '
                      'haben dir einen Link geschickt (auch im Spam-Ordner '
                      'schauen).'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: () async {
                          await konto.neuLaden();
                          if (context.mounted && !konto.emailBestaetigt) {
                            meldung(context, 'Noch nicht bestätigt.');
                          }
                        },
                        child: const T('Ich habe bestätigt'),
                      ),
                      TextButton(
                        onPressed: () async {
                          try {
                            await konto.bestaetigungSenden();
                            if (context.mounted) {
                              meldung(context, 'E-Mail erneut gesendet.');
                            }
                          } catch (e) {
                            if (context.mounted) meldung(context, '$e');
                          }
                        },
                        child: const T('Erneut senden'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (lokal > 0)
          Card(
            child: ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(trx('{} Fänge nur auf diesem Handy', [lokal])),
              subtitle: const T('Ins Konto hochladen (zuerst privat)'),
              onTap: () => _hochladen(context),
            ),
          ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const T('Mein öffentliches Profil'),
            subtitle: const T('So sehen dich andere'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => profilOeffnen(context, konto.uid!, konto.name ?? ''),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.groups_2_outlined),
            title: const T('Mein Verein'),
            subtitle: Text(tr(konto.verein.isEmpty
                ? 'Freiwillig – für die Vereins-Rangliste'
                : konto.verein)),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _vereinWaehlen(context, konto),
          ),
        ),
        if (konto.blockiert.isNotEmpty)
          ExpansionTile(
            leading: const Icon(Icons.block),
            title: Text(trx('Blockierte Nutzer ({})', [konto.blockiert.length])),
            children: [
              for (final e in konto.blockiert.entries)
                ListTile(
                  title: Text(tr(at(e.value))),
                  trailing: TextButton(
                    onPressed: () => fangDienst.entblocken(konto.uid!, e.key),
                    child: const T('Aufheben'),
                  ),
                ),
            ],
          ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: const T('Abmelden'),
          onTap: () {
            Navigator.of(context).popUntil((r) => r.isFirst);
            konto.abmelden();
          },
        ),
        ListTile(
          leading: Icon(Icons.delete_forever,
              color: Theme.of(context).colorScheme.error),
          title: const T('Konto und alle Daten löschen'),
          onTap: () => _loeschen(context),
        ),
      ],
    );
  }
}

class AnmeldeFormular extends StatefulWidget {
  const AnmeldeFormular({super.key});

  @override
  State<AnmeldeFormular> createState() => _AnmeldenState();
}

class _AnmeldenState extends State<AnmeldeFormular> {
  bool _neu = false;
  bool _laedt = false;
  bool _agb = false;
  String? _fehler;
  final _email = TextEditingController();
  final _passwort = TextEditingController();
  final _name = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _passwort.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _los() async {
    final konto = KontoScope.of(context)!;
    if (_neu) {
      final problem = Konto.nameProblem(_name.text);
      if (problem != null) return setState(() => _fehler = trx('Name: {}', [problem]));
      if (!_agb) {
        return setState(() => _fehler = 'Bitte die Regeln bestätigen.');
      }
    }
    setState(() {
      _laedt = true;
      _fehler = null;
    });
    try {
      if (_neu) {
        await konto.registrieren(_email.text, _passwort.text, _name.text);
      } else {
        await konto.anmelden(_email.text, _passwort.text);
      }
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    } on KontoFehler catch (e) {
      if (mounted) setState(() => _fehler = e.text);
    } catch (e) {
      if (mounted) setState(() => _fehler = trx('Fehler: {}', [e]));
    } finally {
      if (mounted) setState(() => _laedt = false);
    }
  }

  Future<void> _vergessen() async {
    try {
      await KontoScope.of(context)!.passwortVergessen(_email.text);
      if (mounted) meldung(context, 'E-Mail zum Zurücksetzen verschickt.');
    } on KontoFehler catch (e) {
      if (mounted) setState(() => _fehler = e.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: T('Anmelden')),
            ButtonSegment(value: true, label: T('Registrieren')),
          ],
          selected: {_neu},
          onSelectionChanged: (s) => setState(() {
            _neu = s.first;
            _fehler = null;
          }),
        ),
        const SizedBox(height: 16),
        if (_neu) ...[
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: tr('Dein @Name (einzigartig, öffentlich)'),
              prefixText: '@',
              helperText: tr('Kein echter Name nötig, z. B. hechtjaeger99'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          decoration: InputDecoration(labelText: tr('E-Mail')),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _passwort,
          obscureText: true,
          decoration: InputDecoration(labelText: tr('Passwort')),
          onSubmitted: (_) => _los(),
        ),
        if (_neu)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _agb,
            onChanged: (v) => setState(() => _agb = v ?? false),
            title: const T(
              'Ich akzeptiere die Nutzungsbedingungen und halte mich an die '
              'Regeln: keine Beleidigungen, nur eigene Fotos, keine '
              'untermaßigen oder geschonten Fische entnehmen. Ich bin '
              'mindestens 14 oder habe die Erlaubnis meiner Eltern.',
            ),
          ),
        if (_neu)
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => webseiteOeffnen('nutzungsbedingungen'),
                child: const T('Nutzungsbedingungen'),
              ),
              TextButton(
                onPressed: () => webseiteOeffnen('datenschutz'),
                child: const T('Datenschutz'),
              ),
            ],
          ),
        if (_fehler != null) ...[
          const SizedBox(height: 12),
          Text(tr(_fehler!),
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _laedt ? null : _los,
          child: _laedt
              ? const SizedBox.square(
                  dimension: 20, child: CircularProgressIndicator())
              : Text(tr(_neu ? 'Konto erstellen' : 'Anmelden')),
        ),
        if (!_neu)
          TextButton(
            onPressed: _vergessen,
            child: const T('Passwort vergessen?'),
          ),
        const SizedBox(height: 16),
        const HinweisKarte(
          'Deine Fänge sind standardmäßig öffentlich – mit Nutzername, '
          'Fischart, Größe und Gewässer. Fangorte sind immer privat – nur '
          'du siehst sie. Auch der Betreiber kann darauf zugreifen.',
        ),
      ],
    );
  }
}

/// Startbildschirm: Ohne Anmeldung kommt man nicht in die App.
class AnmeldeSeite extends StatelessWidget {
  const AnmeldeSeite({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              children: [
                const SizedBox(height: 24),
                const Text('🎣', style: TextStyle(fontSize: 56)),
                T('Austro Angler', style: text.headlineMedium),
                const T('Fischen im Bezirk Braunau und Umgebung'),
                const Expanded(child: AnmeldeFormular()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}


Future<void> _vereinWaehlen(BuildContext context, Konto konto) async {
  final eingabe = TextEditingController(text: konto.verein);
  final neu = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const T('Mein Verein'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Autocomplete<String>(
            initialValue: TextEditingValue(text: konto.verein),
            optionsBuilder: (v) => vereine
                .map((x) => x.name)
                .where((n) => n.toLowerCase().contains(v.text.toLowerCase())),
            onSelected: (v) => eingabe.text = v,
            fieldViewBuilder: (context, controller, focus, _) => TextField(
              controller: controller,
              focusNode: focus,
              maxLength: 60,
              decoration: InputDecoration(
                hintText: tr('z. B. SAC Mattig Braunau'),
              ),
              onChanged: (v) => eingabe.text = v,
            ),
          ),
          const T('Leer lassen = kein Verein. Ab jetzt zählen deine '
              'neuen Fänge für deinen Verein.'),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const T('Abbrechen')),
        FilledButton(
            onPressed: () => Navigator.pop(context, eingabe.text.trim()),
            child: const T('Speichern')),
      ],
    ),
  );
  if (neu == null) return;
  try {
    await konto.vereinSetzen(neu);
  } catch (_) {
    if (context.mounted) meldung(context, 'Speichern fehlgeschlagen.');
  }
}

/// Nach der Anmeldung: Ohne bestätigte E-Mail geht es nicht weiter.
class BestaetigenSeite extends StatefulWidget {
  const BestaetigenSeite({super.key});

  @override
  State<BestaetigenSeite> createState() => _BestaetigenSeiteState();
}

class _BestaetigenSeiteState extends State<BestaetigenSeite>
    with WidgetsBindingObserver {
  bool _prueft = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Zurück aus dem Mail-Programm: gleich nachsehen, ob schon bestätigt.
  @override
  void didChangeAppLifecycleState(AppLifecycleState zustand) {
    if (zustand == AppLifecycleState.resumed) _pruefen(still: true);
  }

  Future<void> _pruefen({bool still = false}) async {
    if (_prueft) return;
    setState(() => _prueft = true);
    final konto = KontoScope.of(context)!;
    try {
      await konto.neuLaden();
      if (!still && mounted && !konto.emailBestaetigt) {
        meldung(context,
            'Noch nicht bestätigt. Tippe zuerst auf den Link in der E-Mail.');
      }
    } catch (_) {
      if (!still && mounted) meldung(context, 'Keine Verbindung.');
    } finally {
      if (mounted) setState(() => _prueft = false);
    }
  }

  Future<void> _nochmalSenden() async {
    try {
      await KontoScope.of(context)!.bestaetigungSenden();
      if (mounted) meldung(context, 'E-Mail erneut gesendet.');
    } on KontoFehler catch (e) {
      if (mounted) meldung(context, e.text);
    } catch (_) {
      if (mounted) {
        meldung(context, 'Zu viele Versuche – bitte später nochmal.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context)!;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(24),
              shrinkWrap: true,
              children: [
                const Text('📧',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                T('Bitte bestätige deine E-Mail',
                    textAlign: TextAlign.center, style: text.headlineSmall),
                const SizedBox(height: 12),
                Text(
                  trx('Wir haben einen Link an\n{}\ngeschickt. Tippe darauf und komm dann hierher zurück. Schau auch im Spam-Ordner nach.', [konto.nutzer?.email ?? '']),
                  textAlign: TextAlign.center,
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _prueft ? null : _pruefen,
                  child: Text(tr(_prueft ? 'Prüfe …' : 'Ich habe bestätigt')),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _nochmalSenden,
                  child: const T('E-Mail nochmal senden'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: konto.abmelden,
                  child: const T('Abmelden / andere E-Mail verwenden'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
