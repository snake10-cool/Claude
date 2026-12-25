import 'package:flutter/material.dart';

import 'bild.dart';
import 'blaetter.dart';
import 'filter.dart';
import 'main.dart';
import 'modelle.dart';
import 'speicher.dart';

class Start extends StatefulWidget {
  const Start({super.key, required this.speicher});
  final Speicher speicher;

  @override
  State<Start> createState() => _StartState();
}

class _StartState extends State<Start> {
  int _seite = 0;
  Filter _f = const Filter();
  final _suche = TextEditingController();

  Speicher get sp => widget.speicher;
  late final AppLifecycleListener _leben;

  @override
  void initState() {
    super.initState();
    _leben = AppLifecycleListener(onResume: sp.auffrischen);
  }

  @override
  void dispose() {
    _leben.dispose();
    _suche.dispose();
    super.dispose();
  }

  Map<String, (DateTime?, DateTime?)> get _schnell {
    final h = sp.heute;
    DateTime plus(int n) => DateTime(h.year, h.month, h.day + n);
    return {
      'Jederzeit': (null, null),
      'Heute': (h, h),
      'Morgen': (plus(1), plus(1)),
      'Wochenende': h.weekday == 7 ? (h, h) : (plus(6 - h.weekday), plus(7 - h.weekday)),
      '30 Tage': (h, plus(30)),
    };
  }

  Future<void> _datum() async {
    final h = sp.heute;
    final r = await showDateRangePicker(
      context: context,
      firstDate: h,
      lastDate: DateTime(h.year + 2, h.month, h.day),
      initialDateRange: _f.von != null && _f.bis != null && !_f.von!.isBefore(h)
          ? DateTimeRange(start: _f.von!, end: _f.bis!)
          : null,
      helpText: 'Zeitraum wählen',
      saveText: 'Fertig',
    );
    if (r != null) setState(() => _f = _f.mit(zeitraum: (r.start, r.end)));
  }

  Future<void> _filter() async {
    final neu = await showModalBottomSheet<Filter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => FilterBlatt(filter: _f, ausflug: _seite == 1, alles: _seite == 2),
    );
    if (neu != null && mounted) setState(() => _f = neu);
  }

  void _seiteWechseln(int i) => setState(() {
        _seite = i;
        // Kategorien, die es auf der neuen Seite nicht gibt, fallen weg.
        final erlaubt = katsFuer(ausflug: i == 1, alles: i == 2);
        _f = _f.mit(kats: _f.kats.intersection(erlaubt));
      });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: sp,
        builder: (context, _) {
          final liste = _f.anwenden(
            sp.alle.where((e) => switch (_seite) {
                  0 => !e.istAusflug,
                  1 => e.istAusflug,
                  _ => sp.gemerkt.contains(e.id),
                }),
            sp.heute,
          );
          return Scaffold(
            body: RefreshIndicator(
              onRefresh: sp.laden,
              child: CustomScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  _kopf(),
                  SliverToBoxAdapter(child: _filterleiste(context)),
                  SliverToBoxAdapter(child: _status(context, liste.length)),
                  if (liste.isEmpty)
                    SliverToBoxAdapter(child: _leer(context))
                  else
                    SliverList.separated(
                      itemCount: liste.length,
                      separatorBuilder: (_, _) => const Divider(height: 1, indent: 16, endIndent: 16),
                      itemBuilder: (_, i) => Zeile(
                        eintrag: liste[i],
                        speicher: sp,
                        ab: _f.ab(sp.heute),
                        bis: _f.bis,
                      ),
                    ),
                  const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
                ],
              ),
            ),
            bottomNavigationBar: NavigationBar(
              selectedIndex: _seite,
              onDestinationSelected: _seiteWechseln,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event), label: 'Termine'),
                NavigationDestination(icon: Icon(Icons.landscape_outlined), selectedIcon: Icon(Icons.landscape), label: 'Ausflüge'),
                NavigationDestination(icon: Icon(Icons.star_outline), selectedIcon: Icon(Icons.star), label: 'Gemerkt'),
              ],
            ),
          );
        },
      );

  Widget _kopf() => SliverAppBar(
        pinned: true,
        expandedHeight: 170,
        backgroundColor: see,
        foregroundColor: Colors.white,
        title: const Text('Raus in Österreich', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Quellen und Einstellungen',
            icon: const Icon(Icons.tune),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              useSafeArea: true,
              builder: (_) => QuellenBlatt(speicher: sp),
            ),
          ),
        ],
        flexibleSpace: const FlexibleSpaceBar(background: Bergsee()),
      );

  Widget _filterleiste(BuildContext context) {
    final schnell = _schnell;
    final eigen = !schnell.values.contains((_f.von, _f.bis));
    String kurz(DateTime d) => '${d.day}.${d.month}.';
    return ColoredBox(
      color: see,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _suche,
                onChanged: (t) => setState(() => _f = _f.mit(suche: t)),
                textInputAction: TextInputAction.search,
                style: const TextStyle(color: Color(0xFF12292C)),
                decoration: InputDecoration(
                  hintText: 'Name, Ort, Stichwort',
                  hintStyle: const TextStyle(color: Color(0xFF4B6265)),
                  prefixIcon: const Icon(Icons.search, color: see),
                  suffixIcon: _f.suche.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Suche löschen',
                          icon: const Icon(Icons.close, color: see),
                          onPressed: () => setState(() {
                            _suche.clear();
                            _f = _f.mit(suche: '');
                          }),
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: _f.anzahl > 0,
              label: Text('${_f.anzahl}'),
              backgroundColor: rot,
              textColor: Colors.white,
              child: IconButton.filled(
                tooltip: 'Filter',
                style: IconButton.styleFrom(
                  backgroundColor: sonne,
                  foregroundColor: const Color(0xFF12292C),
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.filter_list),
                onPressed: _filter,
              ),
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(spacing: 8, children: [
            for (final e in schnell.entries)
              _Chip(
                text: e.key,
                an: !eigen && (_f.von, _f.bis) == e.value,
                tippen: () => setState(() => _f = _f.mit(zeitraum: e.value)),
              ),
            _Chip(
              text: eigen ? '${kurz(_f.von!)} bis ${kurz(_f.bis!)}' : 'Datum wählen',
              an: eigen,
              tippen: _datum,
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _status(BuildContext context, int n) {
    final t = Theme.of(context).textTheme;
    final zeit = sp.stand;
    final heute = zeit != null && nurTag(zeit) == sp.heute;
    final wann = zeit == null
        ? ''
        : ', Stand ${heute ? '' : '${zeit.day}.${zeit.month}. '}${uhrzeit(zeit)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$n Treffer${_seite == 1 ? '' : wann}', style: t.titleMedium),
        if (sp.laedt)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(children: [
              SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 10),
              Expanded(child: Text('Neue Termine werden geladen …')),
            ]),
          )
        else if (sp.fehler.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${sp.fehler.join(' und ')} war nicht vollständig erreichbar. Zum Neuladen nach unten ziehen.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ]),
    );
  }

  Widget _leer(BuildContext context) {
    final leereListe = _seite == 2 && sp.gemerkt.isEmpty;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
        Text(leereListe
            ? 'Noch nichts gemerkt. Tippe bei einem Eintrag auf den Stern.'
            : 'Nichts gefunden. Nimm einen Filter weg oder wähle einen längeren Zeitraum.'),
        if (!leereListe)
          OutlinedButton(
            onPressed: () => setState(() {
              _suche.clear();
              _f = const Filter();
            }),
            child: const Text('Filter zurücksetzen'),
          ),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.an, required this.tippen});
  final String text;
  final bool an;
  final VoidCallback tippen;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(text),
        selected: an,
        showCheckmark: false,
        onSelected: (_) => tippen(),
        backgroundColor: see,
        selectedColor: sonne,
        side: BorderSide(color: an ? sonne : Colors.white54),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(
          color: an ? const Color(0xFF12292C) : Colors.white,
          fontWeight: FontWeight.w600,
        ),
      );
}

const _symbole = {
  'musik': Icons.music_note,
  'kultur': Icons.theater_comedy,
  'sport': Icons.sports,
  'messe': Icons.storefront,
  'essen': Icons.restaurant,
  'natur': Icons.forest,
  'berg': Icons.landscape,
  'burg': Icons.castle,
  'museum': Icons.museum,
  'familie': Icons.attractions,
  'sonst': Icons.event,
};

class Zeile extends StatelessWidget {
  const Zeile({super.key, required this.eintrag, required this.speicher, required this.ab, this.bis});
  final Eintrag eintrag;
  final Speicher speicher;
  final DateTime ab;
  final DateTime? bis;

  @override
  Widget build(BuildContext context) {
    final e = eintrag, t = Theme.of(context).textTheme, c = Theme.of(context).colorScheme;
    final termin = e.istAusflug ? null : e.terminAb(ab, bis);
    final weitere = e.termine.where((x) => !nurTag(x.bis).isBefore(ab)).length - 1;
    final gemerkt = speicher.gemerkt.contains(e.id);
    return InkWell(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        useSafeArea: true,
        builder: (_) => DetailBlatt(eintrag: e, speicher: speicher),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox.square(
            dimension: 60,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: termin == null ? see : rot,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: termin == null
                    ? Icon(_symbole[e.kat], color: Colors.white, size: 30)
                    : MediaQuery.withNoTextScaling(
                        child: FittedBox(fit: BoxFit.scaleDown, child: _tag(termin))),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3, children: [
              Text(e.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.2)),
              Text(termin?.text ?? e.saison, style: TextStyle(color: c.onSurfaceVariant)),
              Text(e.ortText, style: TextStyle(color: c.onSurfaceVariant)),
              Text(
                [
                  kategorien[e.kat]!,
                  if (e.dauer != null) dauerNamen[e.dauer]!,
                  if (e.merkmale.contains('g')) 'Gratis',
                  if (e.vorlaeufig) 'Vorläufig',
                  if (weitere > 0) '$weitere weitere${weitere == 1 ? 'r Termin' : ' Termine'}',
                ].join(' · '),
                style: TextStyle(color: c.primary, fontWeight: FontWeight.w600),
              ),
            ]),
          ),
          IconButton(
            tooltip: gemerkt ? 'Nicht mehr merken' : 'Merken',
            icon: Icon(gemerkt ? Icons.star : Icons.star_outline, color: gemerkt ? rot : null),
            onPressed: () => speicher.merken(e.id),
          ),
        ]),
      ),
    );
  }

  Widget _tag(Termin termin) {
    // Läuft die Veranstaltung schon, zählt der erste gesuchte Tag.
    final d = nurTag(termin.von).isBefore(ab) ? ab : termin.von;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('${d.day}.',
          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1)),
      Text(monate[d.month - 1].length > 4 ? '${monate[d.month - 1].substring(0, 3)}.' : monate[d.month - 1],
          style: const TextStyle(color: Colors.white, fontSize: 13)),
    ]);
  }
}
