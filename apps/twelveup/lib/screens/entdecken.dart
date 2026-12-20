import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../dienste/daten_extra.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/chat.dart';
import '../widgets/effekte.dart';
import '../widgets/gemeinsam.dart';
import 'anpassen.dart';
import 'app_detail.dart';
import 'profil.dart';

/// Alle Leute und Apps, mit Suche und Filter nach Spezialgebieten.
class EntdeckenScreen extends StatefulWidget {
  const EntdeckenScreen({super.key});

  @override
  State<EntdeckenScreen> createState() => _EntdeckenScreenState();
}

class _EntdeckenScreenState extends State<EntdeckenScreen> {
  String _suche = '';
  String? _spezial;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    bool passt(String s) =>
        _suche.isEmpty || s.toLowerCase().contains(_suche.toLowerCase());
    final leute =
        d.profile.values
            .where(
              (p) => p.id != Daten.ichId && !d.ich.blockiert.contains(p.id),
            )
            .where((p) => passt(p.name) || passt(p.bio))
            .where((p) => _spezial == null || p.spezial.contains(_spezial))
            .toList()
          ..sort((a, b) => b.gesamtPunkte.compareTo(a.gesamtPunkte));
    final apps =
        d.apps.values
            .where(
              (a) => !a.entfernt && !d.ich.blockiert.contains(a.besitzerId),
            )
            .where((a) => passt(a.name) || passt(a.beschreibung))
            .toList()
          ..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('Entdecken')),
          actions: leistenAktionen(context),
          bottom: TabBar(
            tabs: [
              Tab(text: tr('Leute ({n})', {'n': leute.length})),
              Tab(text: tr('Apps ({n})', {'n': apps.length})),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: tr('Suchen'),
                  isDense: true,
                ),
                onChanged: (s) => setState(() => _suche = s),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final s in spezialgebiete)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilterChip(
                                  label: Text(tr(s)),
                                  selected: _spezial == s,
                                  onSelected: (v) =>
                                      setState(() => _spezial = v ? s : null),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (leute.isEmpty) Leer(tr('Niemand gefunden.')),
                      for (final p in leute)
                        Card(
                          child: ListTile(
                            leading: Avatar(p, groesse: 40, mitRahmen: true),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    p.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (p.pro) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.workspace_premium, size: 16),
                                ],
                                if (p.mentor) ...[
                                  const SizedBox(width: 6),
                                  const Icon(Icons.school_outlined, size: 16),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              p.status.isEmpty ? p.bio : p.status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => oeffneProfil(context, p.id),
                          ),
                        ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      if (apps.isEmpty) Leer(tr('Keine App gefunden.')),
                      for (final a in apps)
                        Card(
                          child: ListTile(
                            leading: AppSymbol(a),
                            title: Text(a.name),
                            subtitle: Text(
                              '${tr(a.kategorie.titel)} · ${profilName(d, a.besitzerId)}${a.produktionszugang ? ' · ${tr('im Store')}' : ''}',
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AppDetailScreen(appId: a.id),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void oeffneProfil(BuildContext context, String id) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => ProfilSeite(profilId: id)));

/// Kopf mit Banner und animiertem Hintergrund (Profil- und App-Seite).
class SeitenKopf extends StatelessWidget {
  const SeitenKopf({
    super.key,
    required this.gestaltung,
    required this.bild,
    required this.titel,
    this.untertitel,
    this.hoehe = 150,
  });

  final Gestaltung gestaltung;
  final Widget bild;
  final String titel;
  final String? untertitel;
  final double hoehe;

  @override
  Widget build(BuildContext context) {
    final v = bannerVerlaeufe[gestaltung.banner % bannerVerlaeufe.length];
    final s = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: hoehe + 44,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: hoehe,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: v,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: EffektHintergrund(
                  art: gestaltung.hintergrund,
                  farbe: Colors.white,
                ),
              ),
              Positioned(
                left: 16,
                top: hoehe - 46,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: s.surface,
                    shape: BoxShape.circle,
                  ),
                  child: bild,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titel,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (untertitel != null && untertitel!.isNotEmpty)
                Text(
                  untertitel!,
                  style: TextStyle(
                    color: Color(gestaltung.akzent ?? s.primary.toARGB32()),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Profilseite einer Person (ähnlich wie bei Discord).
class ProfilSeite extends StatelessWidget {
  const ProfilSeite({super.key, required this.profilId});

  final String profilId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final p = d.profile[profilId];
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Leer(tr('Profil nicht gefunden.')),
      );
    }
    final ich = p.id == Daten.ichId;
    final apps = d.apps.values
        .where((a) => a.besitzerId == p.id && !a.entfernt)
        .toList();
    final akzent = p.gestaltung.akzent == null
        ? null
        : Color(p.gestaltung.akzent!);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          if (ich)
            IconButton(
              tooltip: tr('Profil gestalten'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ProfilAnpassen()),
              ),
              icon: const Icon(Icons.brush_outlined),
            )
          else
            PopupMenuButton<String>(
              onSelected: (w) {
                if (w == 'block') {
                  d.blockieren(p.id);
                  Navigator.pop(context);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'block', child: Text(tr('Blockieren'))),
              ],
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SeitenKopf(
            gestaltung: p.gestaltung,
            bild: Avatar(p, groesse: 84, mitRahmen: true),
            titel: ich ? '${p.name} (${tr('Du')})' : p.name,
            untertitel: p.status,
            hoehe: 160,
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (p.pro)
                      Chip(
                        avatar: const Icon(Icons.workspace_premium, size: 18),
                        label: const Text('Pro'),
                      ),
                    if (p.mentor)
                      Chip(
                        avatar: const Icon(Icons.school_outlined, size: 18),
                        label: Text(tr('Mentor')),
                      ),
                    Chip(
                      label: Text(
                        tr('Zuverlässigkeit {z} %', {'z': p.zuverlaessigkeit}),
                      ),
                    ),
                  ],
                ),
                if (p.bio.isNotEmpty) ...[Titel(tr('Über mich')), Text(p.bio)],
                if (p.spezial.isNotEmpty) ...[
                  Titel(tr('Spezialgebiete')),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in p.spezial)
                        Chip(
                          label: Text(tr(s)),
                          backgroundColor: akzent?.withValues(alpha: .15),
                        ),
                    ],
                  ),
                ],
                if (p.geraet.isNotEmpty) ...[
                  Titel(tr('Gerät')),
                  Text('${p.geraet} · Android ${androidVersion(p.android)}'),
                ],
                Titel(tr('Abzeichen')),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (p.abzeichen.isEmpty) Text(tr('Noch keine.')),
                    for (final a in p.abzeichen)
                      if (abzeichenInfo[a] != null)
                        Chip(
                          avatar: Icon(abzeichenInfo[a]!.$1, size: 18),
                          label: Text(tr(abzeichenInfo[a]!.$2)),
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
                if (apps.isNotEmpty) ...[
                  Titel(tr('Apps')),
                  for (final a in apps)
                    Card(
                      child: ListTile(
                        leading: AppSymbol(a, groesse: 38),
                        title: Text(a.name),
                        subtitle: Text(
                          a.produktionszugang ? tr('im Store') : tr('im Test'),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AppDetailScreen(appId: a.id),
                          ),
                        ),
                      ),
                    ),
                ],
                if (!ich) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChatScreen(
                          titel: p.name,
                          nachrichten: d.direktChat(p.id),
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.mail_outline),
                    label: Text(tr('Nachricht schreiben')),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
