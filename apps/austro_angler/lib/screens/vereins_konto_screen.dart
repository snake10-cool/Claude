import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../main.dart';
import '../services/fang_dienst.dart';
import '../services/fern_konfig.dart';
import '../services/vereine.dart';
import '../i18n/sprache.dart';
import 'konto_screen.dart';
import 'widgets.dart';

/// „Mein Verein“ oben in Vereine & Verbände: eigene Vereine, anlegen,
/// mit Code beitreten (Schalter `vereins_konto`).
class MeineVereineKarte extends StatefulWidget {
  const MeineVereineKarte({super.key});

  @override
  State<MeineVereineKarte> createState() => _MeineVereineKarteState();
}

class _MeineVereineKarteState extends State<MeineVereineKarte> {
  Stream<Map<String, String>>? _meine;
  String? _uid;
  bool _arbeitet = false;

  Future<void> _anlegen() async {
    final konto = KontoScope.of(context)!;
    final name = TextEditingController();
    final ort = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Verein anlegen'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              maxLength: 60,
              decoration: InputDecoration(labelText: tr('Name des Vereins')),
            ),
            TextField(
              controller: ort,
              maxLength: 60,
              decoration: InputDecoration(labelText: tr('Ort')),
            ),
            const T('Du wirst Admin des Vereins und bekommst einen Code, '
                'mit dem deine Mitglieder beitreten.'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const T('Anlegen')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    if (name.text.trim().length < 3) {
      meldung(context, 'Der Name braucht mindestens 3 Zeichen.');
      return;
    }
    setState(() => _arbeitet = true);
    try {
      final id = await vereinsDienst.anlegen(
        uid: konto.uid!,
        nutzerName: konto.name ?? '',
        name: name.text.trim(),
        ort: ort.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => VereinsKontoScreen(id)));
    } catch (e) {
      if (mounted) meldung(context, trx('Hat nicht geklappt: {}', ['$e']));
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  Future<void> _beitreten() async {
    final konto = KontoScope.of(context)!;
    final code = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Mit Code beitreten'),
        content: TextField(
          controller: code,
          maxLength: 6,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: tr('Vereins-Code')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const T('Beitreten')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _arbeitet = true);
    try {
      final id = await vereinsDienst.beitreten(
          konto.uid!, konto.name ?? '', code.text);
      if (!mounted) return;
      Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => VereinsKontoScreen(id)));
    } catch (e) {
      if (mounted) {
        meldung(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    final uid = konto?.uid;
    if (uid == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.home_work_outlined),
          title: const T('Mein Verein'),
          subtitle: const T('Melde dich an, um einen Verein anzulegen oder '
              'mit Code beizutreten.'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const KontoScreen())),
        ),
      );
    }
    if (_uid != uid) {
      _uid = uid;
      _meine = vereinsDienst.meine(uid);
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Titel('🏠 Mein Verein'),
            StreamBuilder<Map<String, String>>(
              stream: _meine,
              builder: (context, snap) {
                final meine = snap.data ?? const <String, String>{};
                if (meine.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: T('Leg deinen Verein an oder tritt mit dem Code '
                        'deines Vereins bei: Mitgliederliste, Regeln, '
                        'Termine und Vereins-Fangstatistik an einem Ort.'),
                  );
                }
                return Column(
                  children: [
                    for (final e in meine.entries)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(child: Icon(Icons.groups)),
                        title: Text(e.value),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => VereinsKontoScreen(e.key))),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _arbeitet ? null : _anlegen,
                  icon: const Icon(Icons.add),
                  label: const T('Verein anlegen'),
                ),
                OutlinedButton.icon(
                  onPressed: _arbeitet ? null : _beitreten,
                  icon: const Icon(Icons.vpn_key_outlined),
                  label: const T('Mit Code beitreten'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Seite eines Vereins: Regeln, Code, Termine, Mitglieder, Fangstatistik.
class VereinsKontoScreen extends StatefulWidget {
  const VereinsKontoScreen(this.id, {super.key});

  final String id;

  @override
  State<VereinsKontoScreen> createState() => _VereinsKontoScreenState();
}

class _VereinsKontoScreenState extends State<VereinsKontoScreen> {
  late final _verein = vereinsDienst.verein(widget.id);
  late final _mitglieder = vereinsDienst.mitglieder(widget.id);
  late final _termine = fangDienst.vereinsTermine(widget.id);
  Future<String?>? _code;
  Future<VereinsStatistik>? _statistik;

  Future<void> _regelnBearbeiten(VereinsKonto v) async {
    final text = TextEditingController(text: v.regeln);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Regeln & Hinweise'),
        content: TextField(
          controller: text,
          maxLines: 10,
          maxLength: 3000,
          decoration: InputDecoration(
              hintText: tr('z. B. Fangbuch bis 31.1. abgeben, Arbeitseinsätze, '
                  'Entnahmelimits am Vereinsgewässer …')),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const T('Speichern')),
        ],
      ),
    );
    if (ok == true) await vereinsDienst.regelnSetzen(v.id, text.text);
  }

  Future<void> _terminAnlegen() async {
    final text = TextEditingController();
    final datum = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Termin eintragen'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: datum,
                decoration: InputDecoration(
                    labelText: tr('Datum, z. B. Sa, 12.4. 8:00'))),
            TextField(
                controller: text,
                decoration: InputDecoration(labelText: tr('Was?'))),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const T('Abbrechen')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const T('Speichern')),
        ],
      ),
    );
    if (ok != true || text.text.trim().isEmpty) return;
    await fangDienst.vereinsTerminAnlegen(
        widget.id, text.text.trim(), datum.text.trim());
  }

  Future<VereinsStatistik> _statistikLaden(List<VereinsMitglied> m) async {
    final faenge = await vereinsDienst.faenge(m);
    final jahr = DateTime(DateTime.now().year);
    final st = vereinsStatistik(faenge, {for (final x in m) x.uid: x.name},
        ab: jahr);
    // Zusammenfassung ablegen – sichtbar je nach Einstellung des Admins.
    vereinsDienst
        .fanglisteVeroeffentlichen(widget.id, jahr.year, st)
        .catchError((Object _) {});
    return st;
  }

  Future<void> _verlassen(VereinsKonto v, String uid) async {
    final admin = v.admin == uid;
    final ja = await loeschenBestaetigen(
        context, admin ? 'Den Verein' : 'Deine Mitgliedschaft');
    if (!ja) return;
    try {
      if (admin) {
        await vereinsDienst.aufloesen(v.id, uid);
      } else {
        await vereinsDienst.verlassen(v.id, uid);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) meldung(context, trx('Hat nicht geklappt: {}', ['$e']));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('vereins_konto')) {
      return const FunktionAusSeite('Vereins-Konto');
    }
    final konto = KontoScope.of(context);
    final uid = konto?.uid ?? '';
    final text = Theme.of(context).textTheme;
    return StreamBuilder<VereinsKonto?>(
      stream: _verein,
      builder: (context, snap) {
        final v = snap.data;
        if (v == null) {
          return Scaffold(
            appBar: AppBar(title: const T('Verein')),
            body: Center(
              child: snap.connectionState == ConnectionState.waiting
                  ? const CircularProgressIndicator()
                  : const T('Diesen Verein gibt es nicht mehr.'),
            ),
          );
        }
        final admin = v.admin == uid;
        if (admin) _code ??= vereinsDienst.code(v.id, uid);
        return Scaffold(
          appBar: AppBar(
            title: Text(v.name),
            actions: [
              IconButton(
                tooltip: tr(admin ? 'Verein auflösen' : 'Verein verlassen'),
                icon: Icon(admin ? Icons.delete_outline : Icons.logout),
                onPressed: () => _verlassen(v, uid),
              ),
            ],
          ),
          floatingActionButton: admin
              ? FloatingActionButton.extended(
                  onPressed: _terminAnlegen,
                  icon: const Icon(Icons.event),
                  label: const T('Termin'),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
            children: [
              if (v.ort.isNotEmpty) T(v.ort, style: text.labelLarge),
              Text(trx('Admin: {}', [at(v.adminName)]), style: text.bodySmall),
              if (admin)
                FutureBuilder<String?>(
                  future: _code,
                  builder: (context, s) {
                    final code = s.data;
                    if (code == null) return const SizedBox.shrink();
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.vpn_key),
                        title: SelectableText(code,
                            style: text.headlineSmall
                                ?.copyWith(letterSpacing: 4)),
                        subtitle: const T('Beitritts-Code – nur an '
                            'Vereinsmitglieder weitergeben.'),
                        trailing: IconButton(
                          tooltip: tr('Teilen'),
                          icon: const Icon(Icons.share_outlined),
                          onPressed: () => SharePlus.instance.share(ShareParams(
                              text: trx(
                                  'Tritt unserem Verein „{}“ in Austro Angler '
                                  'bei: Mein Verein → Mit Code beitreten → {}',
                                  [v.name, code]))),
                        ),
                      ),
                    );
                  },
                ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Titel('📋 Regeln & Hinweise')),
                          if (admin)
                            IconButton(
                              tooltip: tr('Bearbeiten'),
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _regelnBearbeiten(v),
                            ),
                        ],
                      ),
                      Text(v.regeln.isEmpty
                          ? tr('Noch keine Regeln eingetragen.')
                          : v.regeln),
                    ],
                  ),
                ),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Titel('📅 Termine'),
                      StreamBuilder<List<Eintrag>>(
                        stream: _termine,
                        builder: (context, s) {
                          final liste = s.data ?? const <Eintrag>[];
                          if (liste.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 6),
                              child: T('Keine Termine eingetragen.'),
                            );
                          }
                          return Column(
                            children: [
                              for (final t in liste)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(Icons.event_note),
                                  title: Text(t.text),
                                  subtitle:
                                      t.bezug.isEmpty ? null : Text(t.bezug),
                                  trailing: admin
                                      ? IconButton(
                                          icon: const Icon(
                                              Icons.delete_outline),
                                          onPressed: () => fangDienst
                                              .vereinsTerminLoeschen(
                                                  v.id, t.id),
                                        )
                                      : null,
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              StreamBuilder<List<VereinsMitglied>>(
                stream: _mitglieder,
                builder: (context, s) {
                  final m = s.data ?? const <VereinsMitglied>[];
                  if (s.hasError) {
                    return const HinweisKarte(
                        'Mitglieder sieht nur, wer selbst Mitglied ist.');
                  }
                  return Column(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Titel(trx('👥 Mitglieder ({})', [m.length])),
                              for (final x in m)
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(x.uid == v.admin
                                      ? Icons.star
                                      : Icons.person_outline),
                                  title: Text(at(x.name)),
                                  subtitle: x.seit == null
                                      ? null
                                      : Text(trx('seit {}',
                                          [datumText(x.seit!)])),
                                  trailing: admin && x.uid != uid
                                      ? IconButton(
                                          tooltip: tr('Entfernen'),
                                          icon: const Icon(
                                              Icons.person_remove_outlined),
                                          onPressed: () => vereinsDienst
                                              .entfernen(v.id, x.uid),
                                        )
                                      : null,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (m.isNotEmpty) _statistikKarte(m, v, admin),
                    ],
                  );
                },
              ),
              const SizedBox(height: 8),
              const HinweisKarte(
                'Vereins-Abo (z. B. Mitgliedsbeiträge, Fangbuch-Abgabe, '
                'mehrere Admins) kommt – bis dahin ist das Vereins-Konto '
                'kostenlos.',
                icon: Icons.workspace_premium_outlined,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statistikKarte(List<VereinsMitglied> m, VereinsKonto v, bool admin) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Titel(trx('📊 Fangstatistik {}', [DateTime.now().year])),
            T('Aus den öffentlichen Fängen der Mitglieder.',
                style: text.bodySmall),
            if (admin)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const T('Fangliste öffentlich'),
                subtitle: T(v.fanglisteOeffentlich
                    ? 'Alle können die Fangliste des Vereins sehen.'
                    : 'Nur Mitglieder sehen die Fangliste.'),
                value: v.fanglisteOeffentlich,
                onChanged: (an) => vereinsDienst
                    .fanglisteSichtbarkeitSetzen(v.id, an)
                    .catchError((Object e) {
                  if (mounted) {
                    meldung(context, trx('Hat nicht geklappt: {}', ['$e']));
                  }
                }),
              )
            else
              T(
                  v.fanglisteOeffentlich
                      ? 'Sichtbarkeit: öffentlich'
                      : 'Sichtbarkeit: nur Mitglieder',
                  style: text.bodySmall),
            const SizedBox(height: 6),
            if (_statistik == null)
              FilledButton.tonalIcon(
                onPressed: () =>
                    setState(() => _statistik = _statistikLaden(m)),
                icon: const Icon(Icons.bar_chart),
                label: const T('Statistik laden'),
              )
            else
              FutureBuilder<VereinsStatistik>(
                future: _statistik,
                builder: (context, s) {
                  final st = s.data;
                  if (st == null) {
                    return s.hasError
                        ? const T('Statistik gerade nicht verfügbar.')
                        : const LinearProgressIndicator();
                  }
                  if (st.faenge == 0) {
                    return const T('Dieses Jahr noch keine öffentlichen Fänge.');
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(trx('{} Fänge · {} Arten',
                          [st.faenge, st.arten.length]),
                          style: text.titleSmall),
                      const SizedBox(height: 6),
                      for (final a in st.arten.take(8))
                        Text(
                          '${tr(artName(a.key))}: ${a.value}'
                          '${st.groessteJeArt[a.key] == null ? '' : ' · ${trx('größter {} cm ({})', [
                                  st.groessteJeArt[a.key]!.cm.toStringAsFixed(0),
                                  at(st.groessteJeArt[a.key]!.name),
                                ])}'}',
                        ),
                      const SizedBox(height: 8),
                      T('Fleißigste Angler', style: text.titleSmall),
                      for (final (i, e) in st.anglerFaenge.take(5).indexed)
                        Text('${i + 1}. ${at(e.key)} – ${e.value}'),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
