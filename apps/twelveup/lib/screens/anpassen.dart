import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/effekte.dart';
import '../widgets/gemeinsam.dart';
import 'entdecken.dart';

const akzentFarben = [
  0xFFE0A100,
  0xFFE58E26,
  0xFFDA4453,
  0xFFAD1457,
  0xFF7E57C2,
  0xFF3D6BFF,
  0xFF1565C0,
  0xFF00897B,
  0xFF2E7D4F,
  0xFF7CB342,
  0xFF6D4C41,
  0xFF546E7A,
];

/// Eigene Profilseite gestalten: Status, Bio, Banner, Hintergrund, Rahmen.
class ProfilAnpassen extends StatefulWidget {
  const ProfilAnpassen({super.key});

  @override
  State<ProfilAnpassen> createState() => _ProfilAnpassenState();
}

class _ProfilAnpassenState extends State<ProfilAnpassen> {
  late final Daten d = DatenScope.of(context);
  late final _name = TextEditingController(text: d.ich.name);
  late final _status = TextEditingController(text: d.ich.status);
  late final _bio = TextEditingController(text: d.ich.bio);

  void _speichern() {
    final p = d.ich;
    if (_name.text.trim().isNotEmpty) p.name = _name.text.trim();
    p.status = _status.text.trim();
    p.bio = _bio.text.trim();
    d.speichern();
  }

  @override
  void dispose() {
    _speichern();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final p = d.ich;
    final g = p.gestaltung;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Profil gestalten')),
        actions: [PunkteChip(p.punkte), const SizedBox(width: 12)],
      ),
      body: ListView(
        children: [
          SeitenKopf(
            gestaltung: g,
            bild: Avatar(p, groesse: 84, mitRahmen: true),
            titel: p.name,
            untertitel: _status.text,
            hoehe: 140,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _name,
                  maxLength: 20,
                  decoration: InputDecoration(labelText: tr('Name')),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _status,
                  maxLength: 60,
                  decoration: InputDecoration(labelText: tr('Status')),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _bio,
                  maxLength: 300,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: tr('Über mich')),
                ),
                GestaltungsWahl(
                  gestaltung: g,
                  mitRahmen: true,
                  onAenderung: () => d.speichern(),
                ),
                Titel(tr('Spezialgebiete')),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in spezialgebiete)
                      FilterChip(
                        label: Text(tr(s)),
                        selected: p.spezial.contains(s),
                        onSelected: (v) {
                          v ? p.spezial.add(s) : p.spezial.remove(s);
                          d.speichern();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Seite einer eigenen App gestalten.
class AppAnpassen extends StatelessWidget {
  const AppAnpassen({super.key, required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId]!;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('App-Seite gestalten')),
        actions: [PunkteChip(d.ich.punkte), const SizedBox(width: 12)],
      ),
      body: ListView(
        children: [
          SeitenKopf(
            gestaltung: a.gestaltung,
            bild: AppSymbol(a, groesse: 80),
            titel: a.name,
            untertitel: tr(a.kategorie.titel),
            hoehe: 140,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: GestaltungsWahl(
              gestaltung: a.gestaltung,
              mitRahmen: false,
              onAenderung: () => d.speichern(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Auswahl von Banner, Hintergrund, Akzentfarbe und Rahmen samt Shop.
class GestaltungsWahl extends StatelessWidget {
  const GestaltungsWahl({
    super.key,
    required this.gestaltung,
    required this.mitRahmen,
    required this.onAenderung,
  });

  final Gestaltung gestaltung;
  final bool mitRahmen;
  final VoidCallback onAenderung;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final g = gestaltung;
    final s = Theme.of(context).colorScheme;

    Future<void> waehlen(ShopArtikel art, void Function() setzen) async {
      if (!d.besitzt(art)) {
        if (art.preis < 0) {
          hinweis(context, tr('Nur mit Pro.'));
          return;
        }
        final ok = await bestaetigen(
          context,
          tr('Kaufen?'),
          tr('„{t}“ kostet {p} Punkte.', {'t': tr(art.titel), 'p': art.preis}),
        );
        if (!ok || !context.mounted) return;
        if (fehler(context, d.kaufen(art))) return;
      }
      setzen();
      onAenderung();
    }

    Widget artikel(ShopArtikel a, bool aktiv, void Function() setzen) =>
        ChoiceChip(
          label: Text(
            d.besitzt(a)
                ? tr(a.titel)
                : a.preis < 0
                ? tr(a.titel)
                : '${tr(a.titel)} · ${a.preis}',
          ),
          avatar: d.besitzt(a)
              ? null
              : const Icon(Icons.hexagon_outlined, size: 16),
          selected: aktiv,
          onSelected: (_) => waehlen(a, setzen),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Titel(tr('Banner')),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < bannerVerlaeufe.length; i++)
              InkWell(
                onTap: () {
                  g.banner = i;
                  onAenderung();
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 54,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(colors: bannerVerlaeufe[i]),
                    border: g.banner == i
                        ? Border.all(color: s.onSurface, width: 3)
                        : null,
                  ),
                ),
              ),
          ],
        ),
        Titel(tr('Animierter Hintergrund')),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final a in shop.where((x) => x.art == 'hintergrund'))
              artikel(a, g.hintergrund == a.id, () => g.hintergrund = a.id),
          ],
        ),
        if (mitRahmen) ...[
          Titel(tr('Rahmen ums Profilbild')),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final a in shop.where((x) => x.art == 'rahmen'))
                artikel(a, g.rahmen == a.id, () => g.rahmen = a.id),
            ],
          ),
          Titel(tr('Akzentfarbe')),
          FarbAuswahl(
            gewaehlt: g.akzent,
            onWahl: (c) {
              g.akzent = c;
              onAenderung();
            },
          ),
        ],
        const SizedBox(height: 8),
        Text(
          tr(
            'Gekaufte Effekte gehören dir für immer. Sie sind nur Aussehen und bringen keinen Vorteil.',
          ),
          style: TextStyle(color: s.outline, fontSize: 13),
        ),
      ],
    );
  }
}

class FarbAuswahl extends StatelessWidget {
  const FarbAuswahl({super.key, required this.gewaehlt, required this.onWahl});

  final int? gewaehlt;
  final void Function(int) onWahl;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final f in akzentFarben)
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onWahl(f),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Color(f),
              shape: BoxShape.circle,
              border: gewaehlt == f
                  ? Border.all(
                      color: Theme.of(context).colorScheme.onSurface,
                      width: 3,
                    )
                  : null,
            ),
          ),
        ),
    ],
  );
}
