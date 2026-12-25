import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../dienste/nutzung.dart';
import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/gemeinsam.dart';
import 'anpassen.dart';
import 'entdecken.dart';
import 'meine_apps.dart';
import 'wiki.dart';
import 'start.dart';

const abzeichenInfo = {
  'ersterTest': (Icons.flag_circle_outlined, 'Erster Test geschafft'),
  'durchgehalten': (Icons.event_available, '16 Tage durchgehalten'),
  'hundert': (Icons.military_tech_outlined, '100 Apps getestet'),
  'bestesFeedback': (Icons.rate_review_outlined, 'Bestes Feedback'),
  'bugJaeger': (Icons.bug_report_outlined, 'Bug-Jäger'),
  'retter': (Icons.support_outlined, 'Retter'),
  'serie30': (Icons.local_fire_department_outlined, '30 Tage Serie'),
  'serie100': (Icons.whatshot_outlined, '100 Tage Serie'),
  'weltenbummler': (Icons.public, 'Weltenbummler'),
  'live': (Icons.celebration_outlined, 'Endlich live'),
};

class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final p = d.ich;
    void oeffne(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Ich')),
        actions: [
          IconButton(
            tooltip: tr('Einstellungen'),
            onPressed: () => oeffne(const EinstellungenScreen()),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Avatar(p, groesse: 64),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            p.name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _nameAendern(context, d),
                          icon: const Icon(Icons.edit, size: 18),
                        ),
                      ],
                    ),
                    if (p.pro)
                      Text(
                        'Pro',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
              PunkteChip(p.punkte),
            ],
          ),
          const SizedBox(height: 16),
          _Balken(
            tr('Vertrauen'),
            p.vertrauen,
            hilfe: p.vertrauen >= Werte.vertrauenHoch
                ? tr('Hoch: alles 20 % billiger')
                : p.vertrauen < Werte.vertrauenNiedrig
                ? tr('Niedrig: alles 50 % teurer')
                : tr('Normal'),
          ),
          _Balken(
            tr('Zuverlässigkeit'),
            p.zuverlaessigkeit,
            hilfe: tr('{d} durchgehalten, {a} abgesprungen', {
              'd': p.durchgehalten,
              'a': p.abgesprungen,
            }),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: Text(tr('Meine Profilseite')),
                  subtitle: Text(tr('So sehen dich die anderen')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => oeffne(const ProfilSeite(profilId: Daten.ichId)),
                ),
                ListTile(
                  leading: const Icon(Icons.brush_outlined),
                  title: Text(tr('Profil gestalten')),
                  subtitle: Text(tr('Banner, Hintergrund, Rahmen, Bio')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => oeffne(const ProfilAnpassen()),
                ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.card_giftcard_outlined),
                  title: Text(tr('Freunde einladen')),
                  subtitle: Text(
                    tr('Dein Code: {c}', {'c': d.einladungscode(p)}),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _einladen(context, d),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.school_outlined),
                  title: Text(tr('Als Mentor helfen')),
                  subtitle: Text(
                    d.kannMentorSein
                        ? tr(
                            'Hilf Neuen beim Antrag: {p} Punkte, wenn ihre App durchkommt.',
                            {'p': Werte.mentorBonus},
                          )
                        : tr(
                            'Geht, sobald eine deiner Apps Produktionszugang hat.',
                          ),
                  ),
                  value: p.mentor,
                  onChanged: d.kannMentorSein
                      ? (v) {
                          p.mentor = v;
                          d.speichern();
                        }
                      : null,
                ),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(tr('Ablehnungs-Wiki')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => oeffne(const WikiScreen()),
                ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.apps),
                  title: Text(tr('Meine Apps')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => oeffne(const MeineAppsScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.leaderboard_outlined),
                  title: Text(tr('Rangliste')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => oeffne(const RanglisteScreen()),
                ),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: Text(tr('TwelveUp Pro')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => oeffne(const ProScreen()),
                ),
                if (d.admin)
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: Text(tr('Admin')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => oeffne(const AdminScreen()),
                  ),
              ],
            ),
          ),
          Titel(tr('Abzeichen')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in abzeichenInfo.entries)
                Opacity(
                  opacity: p.abzeichen.contains(e.key) ? 1 : .35,
                  child: Chip(
                    avatar: Icon(e.value.$1, size: 18),
                    label: Text(tr(e.value.$2)),
                  ),
                ),
            ],
          ),
          Titel(tr('Statistik')),
          Text(
            tr(
              '{n} Apps getestet · {s} Tage Serie · {g} Punkte insgesamt verdient',
              {'n': p.getesteteApps, 's': p.serie, 'g': p.gesamtPunkte},
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _einladen(BuildContext context, Daten d) async {
    final c = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Freunde einladen')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'Gib deinen Code weiter. Hält dein Freund seinen ersten Test ganz durch, bekommt ihr beide {p} Punkte.',
                {'p': Werte.einladungBonus},
              ),
            ),
            const SizedBox(height: 10),
            SelectableText(
              d.einladungscode(d.ich),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            if (d.ich.eingeladenVon == null)
              TextField(
                controller: c,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: tr('Code von einem Freund'),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Schließen')),
          ),
          if (d.ich.eingeladenVon == null)
            FilledButton(
              onPressed: () {
                final f = d.codeEinloesen(c.text);
                Navigator.pop(context);
                hinweis(context, tr(f ?? 'Code eingelöst!'));
              },
              child: Text(tr('Einlösen')),
            ),
        ],
      ),
    );
  }

  Future<void> _nameAendern(BuildContext context, Daten d) async {
    final c = TextEditingController(text: d.ich.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Name')),
        content: TextField(controller: c, maxLength: 20, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('OK')),
          ),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      d.ich.name = c.text.trim();
      d.speichern();
    }
  }
}

class _Balken extends StatelessWidget {
  const _Balken(this.label, this.wert, {required this.hilfe});

  final String label;
  final int wert;
  final String hilfe;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              '$wert %',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: wert / 100,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
        Text(
          hilfe,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.outline,
          ),
        ),
      ],
    ),
  );
}

class RanglisteScreen extends StatelessWidget {
  const RanglisteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    Widget liste(bool monat) {
      final r = d.rangliste(monat: monat);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            monat
                ? tr(
                    'Platz 1 im Monat bekommt einen Monat Pro, Platz 2 und 3 je {p} Punkte. Wer 3 Monate in den Top 3 ist, bekommt ein Jahr Pro.',
                    {'p': Werte.rangPlatz2und3Punkte},
                  )
                : tr('Alle verdienten Punkte seit Beginn.'),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < r.length && i < 50; i++)
            Card(
              color: r[i].id == Daten.ichId
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              child: ListTile(
                leading: SizedBox(
                  width: 30,
                  child: Text(
                    '${i + 1}.',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                title: Row(
                  children: [
                    Avatar(r[i], groesse: 28),
                    const SizedBox(width: 10),
                    Flexible(child: Text(profilName(d, r[i].id))),
                  ],
                ),
                trailing: Text(
                  '${monat ? r[i].monatsPunkte : r[i].gesamtPunkte}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Rangliste')),
          bottom: TabBar(
            tabs: [
              Tab(text: tr('Monat')),
              Tab(text: tr('Gesamt')),
            ],
          ),
        ),
        body: TabBarView(children: [liste(true), liste(false)]),
      ),
    );
  }
}

class ProScreen extends StatelessWidget {
  const ProScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('TwelveUp Pro'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Icon(
            Icons.workspace_premium,
            size: 56,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(height: 10),
          for (final z in [
            'Deine Apps kommen beim Zufall-Knopf und in Schwärmen schneller dran.',
            'Bis zu 3 eigene Apps gleichzeitig statt 1.',
            'Ausführliche Statistiken.',
            'Pro-Abzeichen im Profil.',
            'Keine gekauften Punkte: Pro ist kein Pay-to-Win.',
          ])
            ListTile(
              leading: const Icon(Icons.check),
              title: Text(tr(z)),
              dense: true,
            ),
          const SizedBox(height: 10),
          for (final (t, p) in [
            (tr('Monatlich'), Werte.proMonat),
            (tr('Jährlich'), Werte.proJahr),
            (tr('Einmal für einen App-Test'), Werte.proProTest),
          ])
            Card(
              child: ListTile(
                title: Text(t),
                trailing: Text(
                  p,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            tr(
              'Kaufen geht, sobald die App im Play Store ist. Pro kann man auch über die Rangliste gewinnen.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 12),
          if (!d.online)
            OutlinedButton(
              onPressed: () {
                d.ich.pro = !d.ich.pro;
                d.speichern();
              },
              child: Text(
                d.ich.pro
                    ? tr('Demo: Pro ausschalten')
                    : tr('Demo: Pro einschalten'),
              ),
            ),
        ],
      ),
    );
  }
}

class EinstellungenScreen extends StatelessWidget {
  const EinstellungenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = AussehenScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Einstellungen'))),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(tr('Sprache')),
            trailing: DropdownButton<AppSprache>(
              value: a.sprache,
              underline: const SizedBox.shrink(),
              items: [
                for (final s in AppSprache.values)
                  DropdownMenuItem(value: s, child: Text(tr(s.titel))),
              ],
              onChanged: (s) => a.setzeSprache(s!),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(tr('Farbe der App')),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final f in Farbmodus.values.where(
                    (f) => f != Farbmodus.eigene,
                  ))
                    ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: f.farbe, radius: 8),
                      label: Text(tr(f.titel)),
                      selected: a.farbmodus == f,
                      onSelected: (_) => a.setzeFarbmodus(f),
                    ),
                  ChoiceChip(
                    avatar: CircleAvatar(
                      backgroundColor: a.eigeneFarbe,
                      radius: 8,
                    ),
                    label: Text(tr('Eigene Farbe')),
                    selected: a.farbmodus == Farbmodus.eigene,
                    onSelected: (_) => showModalBottomSheet<void>(
                      context: context,
                      builder: (context) => SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: FarbAuswahl(
                            gewaehlt: a.eigeneFarbe.toARGB32(),
                            onWahl: (c) {
                              a.setzeEigeneFarbe(Color(c));
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: Text(tr('Aussehen')),
            trailing: DropdownButton<ThemeMode>(
              value: a.modus,
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text(tr('Wie das Handy')),
                ),
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: Text(tr('Hell')),
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: Text(tr('Dunkel')),
                ),
              ],
              onChanged: (m) => a.setzeModus(m!),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(tr('Tägliche Erinnerung')),
            subtitle: Text(tr('Jeden Tag um 18 Uhr, solange du Tests hast.')),
            value: d.erinnerung,
            onChanged: (v) {
              d.erinnerung = v;
              d.speichern();
              d.erinnerungPlanen();
            },
          ),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: Text(tr('Nutzungszugriff')),
            subtitle: Text(
              d.ich.nutzungszugriff ? tr('Erlaubt') : tr('Nicht erlaubt'),
            ),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NutzungszugriffErklaerung(),
              ),
            ),
            trailing: TextButton(
              onPressed: Nutzung.instanz.einstellungenOeffnen,
              child: Text(tr('Ändern')),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.block),
            title: Text(
              tr('Blockierte Personen ({n})', {'n': d.ich.blockiert.length}),
            ),
            onTap: () => _blockierte(context, d),
          ),
          ListTile(
            leading: const Icon(Icons.admin_panel_settings_outlined),
            title: Text(
              d.admin
                  ? tr('Admin ist freigeschaltet')
                  : tr('Admin-Code eingeben'),
            ),
            onTap: () => _admin(context, d),
          ),
          if (d.geraeteId != null)
            ListTile(
              leading: const Icon(Icons.phone_android),
              title: Text(tr('Geräte-ID')),
              subtitle: Text(d.geraeteId!),
            ),
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.delete_forever_outlined,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(
              tr('Konto löschen'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            subtitle: Text(
              tr('Profil, Apps, Punkte und Tests werden endgültig gelöscht.'),
            ),
            onTap: () async {
              if (await bestaetigen(
                context,
                tr('Konto wirklich löschen?'),
                tr(
                  'Das kann man nicht rückgängig machen. Ein Pro-Abo kündigst du in Google Play.',
                ),
              )) {
                await d.kontoLoeschen();
              }
            },
          ),
          if (!d.online)
            ListTile(
              leading: const Icon(Icons.restart_alt),
              title: Text(tr('Demo neu starten')),
              subtitle: Text(tr('Setzt alle Testdaten zurück.')),
              onTap: () async {
                if (await bestaetigen(
                  context,
                  tr('Demo neu starten?'),
                  tr('Alle Punkte, Apps und Schwärme werden zurückgesetzt.'),
                )) {
                  await d.zuruecksetzen();
                }
              },
            ),
        ],
      ),
    );
  }

  Future<void> _blockierte(BuildContext context, Daten d) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => ListenableBuilder(
          listenable: d,
          builder: (context, _) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                if (d.ich.blockiert.isEmpty) Leer(tr('Niemand blockiert.')),
                for (final id in d.ich.blockiert)
                  ListTile(
                    leading: Avatar(d.profile[id]),
                    title: Text(profilName(d, id)),
                    trailing: TextButton(
                      onPressed: () => d.entblocken(id),
                      child: Text(tr('Entblocken')),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );

  Future<void> _admin(BuildContext context, Daten d) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Admin-Code')),
        content: TextField(controller: c, autofocus: true, obscureText: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('OK')),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      hinweis(
        context,
        d.adminFreischalten(c.text)
            ? tr('Admin freigeschaltet')
            : tr('Falscher Code'),
      );
    }
  }
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final nachrichten = d.gemeldeteNachrichten;
    final verdacht = d.verdaechtigeBuchungen;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Admin'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Titel(tr('Überblick')),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (l, w) in [
                (tr('Nutzer'), d.profile.length),
                (tr('Mit Nutzungszugriff'), d.anzahlMitNutzungszugriff),
                (tr('Apps'), d.apps.values.where((a) => !a.entfernt).length),
                (
                  tr('Aktive Schwärme'),
                  d.gruppen.values
                      .where((g) => g.phase == GruppenPhase.aktiv)
                      .length,
                ),
                (
                  tr('Produktionszugang'),
                  d.apps.values.where((a) => a.produktionszugang).length,
                ),
              ])
                Chip(label: Text('$l: $w')),
            ],
          ),
          if (d.botVerdacht)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.smart_toy_outlined),
                title: Text(tr('Bot-Verdacht auf diesem Gerät')),
                trailing: TextButton(
                  onPressed: () {
                    d.botVerdacht = false;
                    d.speichern();
                  },
                  child: Text(tr('Erledigt')),
                ),
              ),
            ),
          Titel(tr('Gemeldete Apps ({n})', {'n': d.gemeldeteApps.length})),
          for (final a in d.gemeldeteApps)
            Card(
              child: ListTile(
                leading: AppSymbol(a, groesse: 36),
                title: Text(a.name),
                subtitle: Text(
                  [
                    for (final m in a.meldungen.where((m) => !m.erledigt))
                      tr(m.grund.titel),
                  ].join(', '),
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (w) {
                    if (w == 'frei') d.wiederFreigeben(a);
                    if (w == 'weg') d.appEntfernen(a);
                    if (w == 'sperren') d.sperren(a.besitzerId, 7);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'frei', child: Text(tr('Freigeben'))),
                    PopupMenuItem(value: 'weg', child: Text(tr('Entfernen'))),
                    PopupMenuItem(
                      value: 'sperren',
                      child: Text(tr('Entwickler 7 Tage sperren')),
                    ),
                  ],
                ),
              ),
            ),
          Titel(tr('Gemeldete Nachrichten ({n})', {'n': nachrichten.length})),
          for (final (n, wo) in nachrichten)
            Card(
              child: ListTile(
                title: Text(n.text),
                subtitle: Text(
                  '${profilName(d, n.vonId)} · $wo · ${tr('{n} Meldungen', {'n': n.meldungen.length})}',
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (w) {
                    if (w == 'loeschen') d.nachrichtLoeschen(n);
                    if (w == 'ok') {
                      n.meldungen.clear();
                      d.speichern();
                    }
                    if (w == 'sperren') d.sperren(n.vonId, 7);
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'loeschen',
                      child: Text(tr('Löschen')),
                    ),
                    PopupMenuItem(
                      value: 'ok',
                      child: Text(tr('Ist in Ordnung')),
                    ),
                    PopupMenuItem(
                      value: 'sperren',
                      child: Text(tr('Person 7 Tage sperren')),
                    ),
                  ],
                ),
              ),
            ),
          Titel(tr('Verdächtige Punkte ({n})', {'n': verdacht.length})),
          Text(
            tr('Mehr als {n} Punkte an einem Tag.', {
              'n': Werte.verdachtProTag,
            }),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          for (final b in verdacht.take(50))
            ListTile(
              title: Text(
                '${profilName(d, b.profilId)}: ${b.betrag > 0 ? '+' : ''}${b.betrag}',
              ),
              subtitle: Text('${b.grund} · ${tr('Tag')} ${b.tag}'),
            ),
        ],
      ),
    );
  }
}
