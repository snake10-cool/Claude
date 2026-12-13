import 'package:flutter/material.dart';

import '../services/fern_konfig.dart';
import '../i18n/sprache.dart';

import '../data/fische.dart';
import '../models/bundesland.dart';
import '../main.dart';
import '../services/hintergrund.dart';
import 'kinder_screen.dart';
import 'glossar_screen.dart';
import 'heimat_screen.dart';
import 'widgets.dart';
import '../data/ortsnamen.dart';
import '../design.dart';

class EinstellungenScreen extends StatefulWidget {
  const EinstellungenScreen({super.key});

  @override
  State<EinstellungenScreen> createState() => _EinstellungenScreenState();
}

class _EinstellungenScreenState extends State<EinstellungenScreen> {
  Future<void> _urlaubWaehlen(BuildContext context) async {
    final speicher = SpeicherScope.of(context);
    final land = await showDialog<Bundesland>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const T('Wohin geht der Urlaub?'),
        children: [
          for (final b in sichtbareLaender())
            if (b != speicher.heimatLand)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, b),
                child: Text(b.name),
              ),
        ],
      ),
    );
    if (land == null || !context.mounted) return;
    final heute = DateTime.now();
    final bis = await showDatePicker(
      context: context,
      helpText: tr('Letzter Urlaubstag'),
      firstDate: heute,
      lastDate: heute.add(const Duration(days: 90)),
      initialDate: heute.add(const Duration(days: 7)),
    );
    if (bis == null) return;
    await speicher.urlaubStarten(land, bis);
  }

  @override
  Widget build(BuildContext context) {
    final speicher = SpeicherScope.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const T('Einstellungen')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const T('Mein Heimatort'),
              subtitle: Text(tr(speicher.heimat.isEmpty
                  ? 'Nicht gewählt'
                  : speicher.heimatName)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HeimatScreen())),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Titel('🎨 Aussehen'),
                  const SizedBox(height: 8),
                  T('Design', style: text.titleSmall),
                  const SizedBox(height: 4),
                  SegmentedButton<AppDesign>(
                    showSelectedIcon: false,
                    segments: [
                      for (final d in AppDesign.values)
                        ButtonSegment(value: d, label: T(d.titel)),
                    ],
                    selected: {speicher.design},
                    onSelectionChanged: (s) => speicher.designSetzen(s.first),
                  ),
                  const SizedBox(height: 12),
                  T('Hell oder dunkel', style: text.titleSmall),
                  const SizedBox(height: 4),
                  SegmentedButton<Darstellung>(
                    showSelectedIcon: false,
                    segments: [
                      for (final d in Darstellung.values)
                        ButtonSegment(value: d, label: T(d.titel)),
                    ],
                    selected: {speicher.darstellung},
                    onSelectionChanged: (s) =>
                        speicher.darstellungSetzen(s.first),
                  ),
                  const SizedBox(height: 12),
                  T('Sprache · Language', style: text.titleSmall),
                  const SizedBox(height: 4),
                  DropdownButton<Sprache>(
                    isExpanded: true,
                    value: speicher.sprache,
                    items: [
                      for (final s in Sprache.values)
                        if (s.index <= Sprache.tr.index ||
                            s == speicher.sprache ||
                            funktionAn('neue_sprachen'))
                        DropdownMenuItem(value: s, child: T(s.titel)),
                    ],
                    onChanged: (s) {
                      if (s != null) speicher.spracheSetzen(s);
                    },
                  ),
                ],
              ),
            ),
          ),
          if (funktionAn('ortsnamen'))
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Titel('🏔️ Ortsnamen in Südtirol'),
                    const SizedBox(height: 4),
                    Text(trx('z. B. {}', [
                      ortsname('Bozen, Etsch, Kalterer See', speicher.ortsnamen),
                    ])),
                    const SizedBox(height: 8),
                    SegmentedButton<OrtsnamenArt>(
                      showSelectedIcon: false,
                      segments: [
                        for (final a in OrtsnamenArt.values)
                          ButtonSegment(value: a, label: T(a.titel)),
                      ],
                      selected: {speicher.ortsnamen},
                      onSelectionChanged: (s) =>
                          speicher.ortsnamenSetzen(s.first),
                    ),
                  ],
                ),
              ),
            ),
          if (funktionAn('urlaub') || speicher.imUrlaub)
          Card(
            child: ListTile(
              leading: const Icon(Icons.luggage_outlined),
              title: const T('Urlaubsmodus'),
              subtitle: Text(speicher.imUrlaub
                  ? trx('Regeln von {} bis {}.{}. – danach wieder {}', [
                      speicher.bundesland.name,
                      speicher.urlaubBis!.day,
                      speicher.urlaubBis!.month,
                      speicher.heimatLand.name,
                    ])
                  : tr('Im Urlaub gelten Schonzeiten und Mindestmaße eines '
                      'anderen Bundeslands – automatisch bis zum letzten Tag.')),
              trailing: speicher.imUrlaub
                  ? IconButton(
                      tooltip: tr('Beenden'),
                      icon: const Icon(Icons.close),
                      onPressed: speicher.urlaubBeenden,
                    )
                  : const Icon(Icons.chevron_right),
              onTap: () => _urlaubWaehlen(context),
            ),
          ),
          Fern(
            'kinder',
            child: Card(
              child: ListTile(
                leading: const Text('🧒', style: TextStyle(fontSize: 26)),
                title: const T('Kinder-Modus'),
                subtitle: const T('Große Knöpfe, Sticker statt Punkte, kein '
                    'Feed. Verlassen nur mit Eltern-PIN.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => kinderModusEinschalten(context),
              ),
            ),
          ),
          Fern(
            'widget',
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.widgets_outlined),
                title: const T('Widget „Beißzeit heute“'),
                subtitle: const T('Startbildschirm lange drücken → Widgets → '
                    'Austro Angler. Zeigt Beißindex und Wetter am Heimatort.'),
                trailing: IconButton(
                  tooltip: tr('Jetzt aktualisieren'),
                  icon: const Icon(Icons.refresh),
                  onPressed: () => startbildschirmAktualisieren(speicher),
                ),
              ),
            ),
          ),
          Fern(
            'beissindex',
            child: Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: const T('Beißindex-Push'),
                subtitle: const T('Meldung, wenn morgen top Beißzeit '
                    '(Beißindex ab 80) an deinem Lieblingsgewässer ist.'),
                value: speicher.beissPush,
                onChanged: speicher.beissPushSetzen,
              ),
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.child_care),
              title: const T('Jungangler-Modus'),
              subtitle: const T('Einfache Erklärungen, größere Schrift, '
                  'Begriffe zum Antippen'),
              value: speicher.jungangler,
              onChanged: speicher.junganglerSetzen,
            ),
          ),
          if (speicher.jungangler)
            Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book),
                title: const T('Angel-Wörterbuch'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GlossarScreen())),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Titel('⏳ Schonzeit-Countdown'),
                  T('Für diese Fische zeigt der Gewässer-Tab oben, wie '
                      'lange die Schonzeit noch dauert.',
                      style: text.bodySmall),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final f in fische.where((f) =>
                          !f.ausgestorben && !f.geschuetzt))
                        FilterChip(
                          label: T(f.name),
                          selected: speicher.lieblingsfische.contains(f.id),
                          onSelected: (_) =>
                              speicher.lieblingsfischUmschalten(f.id),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
