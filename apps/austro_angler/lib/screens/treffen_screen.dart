import 'package:flutter/material.dart';

import '../main.dart';
import '../services/alle_gewaesser.dart';
import '../services/wetter.dart';
import '../services/fang_dienst.dart';
import 'profil_screen.dart';
import 'widgets.dart';
import '../services/fern_konfig.dart';
import '../i18n/sprache.dart';

/// Gemeinsame Angeltage planen und zusagen.
class TreffenListe extends StatefulWidget {
  const TreffenListe({super.key});

  @override
  State<TreffenListe> createState() => _TreffenListeState();
}

class _TreffenListeState extends State<TreffenListe>
    with AutomaticKeepAliveClientMixin {
  final _stream = fangDienst.kommendeTreffen();

  @override
  bool get wantKeepAlive => true;

  static const _tage = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];

  Future<void> _neu() async {
    final konto = KontoScope.of(context)!;
    var gewaesser = '';
    var zeit = DateTime.now().add(const Duration(days: 1));
    zeit = DateTime(zeit.year, zeit.month, zeit.day, 6);
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const T('Angeltag planen'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GewaesserFeld(
                  anfang: gewaesser,
                  geaendert: (name, _) => gewaesser = name,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text('${datumText(zeit)} um ${uhrText(zeit)}'),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: zeit,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 180)),
                    );
                    if (d == null || !context.mounted) return;
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(zeit),
                    );
                    setState(
                      () => zeit = DateTime(
                        d.year,
                        d.month,
                        d.day,
                        t?.hour ?? zeit.hour,
                        t?.minute ?? zeit.minute,
                      ),
                    );
                  },
                ),
                TextField(
                  controller: text,
                  maxLength: 300,
                  decoration: InputDecoration(
                    labelText: tr('Infos (z. B. Treffpunkt, Zielfisch)'),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Abbrechen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const T('Veröffentlichen'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (gewaesser.isEmpty) {
      if (mounted) meldung(context, 'Bitte ein Gewässer angeben.');
      return;
    }
    if (!zeit.isAfter(DateTime.now())) {
      if (mounted) meldung(context, 'Der Angeltag liegt in der Vergangenheit.');
      return;
    }
    try {
      await fangDienst.treffenAnlegen(
        uid: konto.uid!,
        name: konto.name ?? '',
        gewaesser: gewaesser,
        zeit: zeit,
        text: text.text.trim(),
      );
    } catch (_) {
      if (mounted) meldung(context, 'Speichern fehlgeschlagen.');
    }
  }

  /// Freunde auswählen und ihnen den Angeltag als Neuigkeit schicken.
  Future<void> _einladen(Treffen t) async {
    final konto = KontoScope.of(context)!;
    final Map<String, String> freunde;
    try {
      freunde = await fangDienst.freunde(konto.uid!).first;
    } catch (_) {
      if (mounted) meldung(context, 'Freunde konnten nicht laden.');
      return;
    }
    if (!mounted) return;
    final offen = {
      for (final f in freunde.entries)
        if (!t.zusagen.containsKey(f.key) && f.key != t.uid) f.key: f.value,
    };
    if (offen.isEmpty) {
      meldung(
          context,
          freunde.isEmpty
              ? 'Du hast noch keine Freunde – füg welche unter Feed → Freunde hinzu.'
              : 'Alle deine Freunde sind schon dabei 🎉');
      return;
    }
    final gewaehlt = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FreundeWahl(offen),
    );
    if (gewaehlt == null || gewaehlt.isEmpty || !mounted) return;
    final text = '${t.gewaesser}, ${_tage[t.zeit.weekday - 1]} '
        '${datumText(t.zeit)} um ${uhrText(t.zeit)}';
    for (final uid in gewaehlt) {
      await fangDienst.nachricht(
          uid, konto.uid!, konto.name ?? '', 'treffen', text);
    }
    if (mounted) {
      meldung(context,
          trx('{} {} eingeladen 🎣', [gewaehlt.length, gewaehlt.length == 1 ? 'Freund' : 'Freunde']));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!funktionAn('angeltage')) return const FunktionAus('Angeltage');
    final konto = KontoScope.of(context)!;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'treffen',
        onPressed: _neu,
        icon: const Icon(Icons.add),
        label: const T('Angeltag planen'),
      ),
      body: StreamBuilder<List<Treffen>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: T('Laden fehlgeschlagen.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final liste = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
            children: [
              if (liste.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: T(
                    'Noch keine Angeltage geplant.\nPlan einen und lade die '
                    'anderen ein! 🎣',
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final t in liste)
                if (!konto.istBlockiert(t.uid))
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_tage[t.zeit.weekday - 1]}, ${datumText(t.zeit)} '
                            'um ${uhrText(t.zeit)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text('📍 ${t.gewaesser}'),
                          _UnwetterHinweis(t,
                              key: ValueKey('${t.id}-${t.zeit}')),
                          if (t.text.isNotEmpty) T(t.text),
                          NutzerLink(t.uid, t.nutzerName,
                              vorsatz: 'Geplant von '),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            children: [
                              Text(trx('Dabei ({}):', [t.zusagen.length])),
                              for (final z in t.zusagen.entries)
                                NutzerLink(z.key, z.value,
                                    stil: Theme.of(context)
                                        .textTheme
                                        .bodyMedium),
                            ],
                          ),
                          _Fahrten(t),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              if (t.zusagen.containsKey(konto.uid))
                                OutlinedButton(
                                  onPressed: () => fangDienst.zusagen(
                                    t.id,
                                    konto.uid!,
                                    konto.name ?? '',
                                    dabei: false,
                                  ),
                                  child: const T('Doch nicht'),
                                )
                              else
                                FilledButton(
                                  onPressed: () => fangDienst.zusagen(
                                    t.id,
                                    konto.uid!,
                                    konto.name ?? '',
                                    dabei: true,
                                  ),
                                  child: const T('Bin dabei! 🙋'),
                                ),
                              const Spacer(),
                              if (t.uid == konto.uid ||
                                  t.zusagen.containsKey(konto.uid))
                                IconButton(
                                  tooltip: tr('Freunde einladen'),
                                  icon: const Icon(Icons.person_add_alt),
                                  onPressed: () => _einladen(t),
                                ),
                              if (t.uid == konto.uid || konto.istAdmin)
                                IconButton(
                                  tooltip: tr('Absagen/Löschen'),
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () =>
                                      fangDienst.treffenLoeschen(t.id),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              const HinweisKarte(
                'Angeltage sehen alle angemeldeten Austro Angler. Trefft '
                'euch an öffentlichen Plätzen und sagt jemandem Bescheid, '
                'wohin ihr geht.',
              ),
            ],
          );
        },
      ),
    );
  }
}


/// Auswahl der Freunde, die eingeladen werden.
class _FreundeWahl extends StatefulWidget {
  const _FreundeWahl(this.freunde);

  final Map<String, String> freunde;

  @override
  State<_FreundeWahl> createState() => _FreundeWahlState();
}

class _FreundeWahlState extends State<_FreundeWahl> {
  final _gewaehlt = <String>{};

  @override
  Widget build(BuildContext context) {
    final liste = widget.freunde.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: T('Wen willst du einladen?',
                style: Theme.of(context).textTheme.titleMedium),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final f in liste)
                  CheckboxListTile(
                    value: _gewaehlt.contains(f.key),
                    title: Text(tr(at(f.value))),
                    onChanged: (an) => setState(() => an == true
                        ? _gewaehlt.add(f.key)
                        : _gewaehlt.remove(f.key)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => _gewaehlt.length == liste.length
                      ? _gewaehlt.clear()
                      : _gewaehlt.addAll(widget.freunde.keys)),
                  child: Text(tr(_gewaehlt.length == liste.length
                      ? 'Keinen'
                      : 'Alle')),
                ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: _gewaehlt.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(_gewaehlt),
                  icon: const Icon(Icons.send),
                  label: Text(trx('Einladen ({})', [_gewaehlt.length])),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fahrgemeinschaften zu einem Angeltag.
class _Fahrten extends StatelessWidget {
  const _Fahrten(this.t);

  final Treffen t;

  Future<void> _eintragen(BuildContext context) async {
    final konto = KontoScope.of(context)!;
    final speicher = SpeicherScope.of(context);
    final alt = t.fahrten[konto.uid];
    var biete = alt?.biete ?? true;
    var plaetze = alt?.plaetze ?? 2;
    final von = TextEditingController(
        text: alt?.von ?? (speicher.heimatName.isEmpty ? '' : speicher.heimatName));
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const T('Fahrgemeinschaft'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: T('Ich fahre')),
                  ButtonSegment(value: false, label: T('Suche Mitfahrt')),
                ],
                selected: {biete},
                onSelectionChanged: (s) => setState(() => biete = s.first),
              ),
              TextField(
                controller: von,
                maxLength: 60,
                decoration: InputDecoration(labelText: tr('Ab wo?')),
              ),
              if (biete)
                Row(
                  children: [
                    const T('Freie Plätze'),
                    const Spacer(),
                    IconButton(
                      onPressed: plaetze > 1
                          ? () => setState(() => plaetze--)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text('$plaetze'),
                    IconButton(
                      onPressed: plaetze < 8
                          ? () => setState(() => plaetze++)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const T('Abbrechen')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const T('Eintragen')),
          ],
        ),
      ),
    );
    if (ok != true || von.text.trim().isEmpty) return;
    try {
      await fangDienst.fahrtSetzen(t.id, konto.uid!,
          name: konto.name ?? '',
          biete: biete,
          plaetze: biete ? plaetze : 0,
          von: von.text.trim());
    } catch (_) {
      if (context.mounted) meldung(context, 'Speichern fehlgeschlagen.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context)!;
    final text = Theme.of(context).textTheme;
    final eigene = t.fahrten[konto.uid];
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final e in t.fahrten.entries)
            if (!konto.istBlockiert(e.key))
              Text(
                tr(e.value.biete
                    ? trx('🚗 {} fährt ab {} – {} {} frei', [at(e.value.name), e.value.von, e.value.plaetze, e.value.plaetze == 1 ? 'Platz' : 'Plätze'])
                    : trx('🙋 {} sucht Mitfahrt ab {}', [at(e.value.name), e.value.von])),
                style: text.bodyMedium,
              ),
          Wrap(
            children: [
              TextButton.icon(
                onPressed: () => _eintragen(context),
                icon: const Icon(Icons.directions_car_outlined, size: 18),
                label: Text(tr(eigene == null
                    ? 'Fahrgemeinschaft'
                    : 'Meinen Eintrag ändern')),
              ),
              if (eigene != null)
                TextButton(
                  onPressed: () => fangDienst.fahrtLoeschen(t.id, konto.uid!),
                  child: const T('Entfernen'),
                ),
            ],
          ),
          if (t.fahrten.isNotEmpty)
            T('Treffpunkt und Uhrzeit am besten persönlich ausmachen.',
                style: text.bodySmall),
        ],
      ),
    );
  }
}


/// Zeigt eine Unwetter-Warnung für Angeltage in den nächsten 7 Tagen.
class _UnwetterHinweis extends StatefulWidget {
  const _UnwetterHinweis(this.t, {super.key});

  final Treffen t;

  @override
  State<_UnwetterHinweis> createState() => _UnwetterHinweisState();
}

class _UnwetterHinweisState extends State<_UnwetterHinweis> {
  Future<String?>? _warnung;

  @override
  void initState() {
    super.initState();
    final t = widget.t;
    final ort = alleGewaesser.zuName(t.gewaesser)?.position;
    if (ort != null && t.zeit.difference(DateTime.now()).inDays <= 6) {
      _warnung = unwetterWarnung(
              ort, t.zeit, t.zeit.add(const Duration(hours: 6)))
          .catchError((_) => null);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_warnung == null) return const SizedBox.shrink();
    return FutureBuilder<String?>(
      future: _warnung,
      builder: (context, snap) {
        final w = snap.data;
        if (w == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(trx('⚠️ Wetter-Warnung: {} angesagt. Sicherheit geht vor!', [w])),
        );
      },
    );
  }
}
