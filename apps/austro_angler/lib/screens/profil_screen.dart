import '../services/fern_konfig.dart';

import 'package:flutter/material.dart';

import '../data/fische.dart';
import '../main.dart';
import '../models/fang.dart';
import '../services/abzeichen.dart';
import '../services/premium_abzeichen.dart';
import '../services/profilrahmen.dart';
import '../services/saison_events.dart';
import '../services/fang_dienst.dart';
import 'fangbuch_screen.dart';
import 'kommentare_screen.dart';
import 'melden.dart';
import 'widgets.dart';
import '../i18n/sprache.dart';

/// Öffnet das öffentliche Profil eines Nutzers.
void profilOeffnen(BuildContext context, String uid, String name) {
  if (uid.isEmpty) return;
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ProfilScreen(uid: uid, name: name),
    ),
  );
}

/// Antippbares "@name", das zum Profil führt.
class NutzerLink extends StatelessWidget {
  const NutzerLink(
    this.uid,
    this.name, {
    super.key,
    this.vorsatz = '',
    this.stil,
  });

  final String uid;
  final String name;
  final String vorsatz;
  final TextStyle? stil;

  @override
  Widget build(BuildContext context) {
    final farbe = Theme.of(context).colorScheme.primary;
    return ListenableBuilder(
      listenable: Listenable.merge([premiumAbzeichen, profilRahmen]),
      builder: (context, _) => InkWell(
        onTap: uid.isEmpty ? null : () => profilOeffnen(context, uid, name),
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: vorsatz),
              TextSpan(
                text: at(name),
                style: TextStyle(color: farbe, fontWeight: FontWeight.w600),
              ),
              if (premiumSichtbar(uid)) const TextSpan(text: ' ⭐'),
              if (rahmenSichtbar(uid) case final r?)
                TextSpan(
                  text: ' ${rahmenEmoji(r)} ${tr(r.titel)}',
                  style: TextStyle(
                      color: rahmenFarbe(r.art),
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600),
                ),
            ],
          ),
          style: stil ?? Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

/// Öffentliches Profil mit Statistik, Abzeichen und allen geteilten Fängen.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key, required this.uid, required this.name});

  final String uid;
  final String name;

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  late final Future<List<Fang>> _faenge = fangDienst.faengeVon(widget.uid);
  late final _info = fangDienst
      .nutzerInfo(widget.uid)
      .catchError(
        (_) => (name: widget.name, verein: '', seit: null as DateTime?),
      );
  Stream<Map<String, String>>? _freunde;
  Stream<bool>? _gesendet;
  Stream<Map<String, String>>? _anMich;

  /// Nur Admin: Premium schenken oder widerrufen (z. B. für Freunde).
  Future<void> _premiumAendern(String w) async {
    final name = at(widget.name);
    final text = switch (w) {
      'premium31' => '$name bekommt 1 Monat Premium.',
      'premium365' => '$name bekommt 1 Jahr Premium.',
      'premium0' => '$name bekommt Premium lebenslang.',
      _ => 'Premium von $name widerrufen?',
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Premium'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const T('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const T('OK'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (w == 'premiumweg') {
        await fangDienst.premiumWiderrufen(widget.uid);
      } else {
        final tage = int.parse(w.substring(7));
        await fangDienst.premiumSchenken(
          widget.uid,
          tage: tage == 0 ? null : tage,
        );
      }
      if (mounted) meldung(context, 'Erledigt ⭐');
    } catch (e) {
      if (mounted) meldung(context, trx('Fehler: {}', [e]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    final ich = konto?.uid;
    final fremd = ich != null && ich != widget.uid;
    if (fremd) {
      _freunde ??= fangDienst.freunde(ich);
      _gesendet ??= fangDienst.anfrageGesendet(ich, widget.uid);
      _anMich ??= fangDienst.anfragenAnMich(ich);
    }
    final blockiert = konto?.istBlockiert(widget.uid) ?? false;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(at(widget.name))),
        actions: [
          if (fremd)
            PopupMenuButton<String>(
              onSelected: (w) {
                if (w == 'melden') {
                  meldenDialog(
                    context,
                    typ: 'nutzer',
                    bezug: '${widget.uid} (${at(widget.name)})',
                    titel: trx('{} melden', [at(widget.name)]),
                    hinweis:
                        'Was ist das Problem? Z. B. Beleidigungen, '
                        'Spam, falsche Angaben.',
                  );
                } else if (w == 'blockieren') {
                  blockierenDialog(context, widget.uid, widget.name);
                } else if (w == 'entblocken') {
                  fangDienst.entblocken(ich, widget.uid);
                } else if (w.startsWith('premium')) {
                  _premiumAendern(w);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'melden',
                  child: T('🚩 Nutzer melden'),
                ),
                if (blockiert)
                  const PopupMenuItem(
                    value: 'entblocken',
                    child: T('🔓 Blockierung aufheben'),
                  )
                else
                  const PopupMenuItem(
                    value: 'blockieren',
                    child: T('🚫 Blockieren'),
                  ),
                if (konto?.istAdmin ?? false) ...const [
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'premium31',
                    child: Text('⭐ Admin: 1 Monat Premium schenken'),
                  ),
                  PopupMenuItem(
                    value: 'premium365',
                    child: Text('⭐ Admin: 1 Jahr Premium schenken'),
                  ),
                  PopupMenuItem(
                    value: 'premium0',
                    child: Text('💎 Admin: Premium lebenslang'),
                  ),
                  PopupMenuItem(
                    value: 'premiumweg',
                    child: Text('✖ Admin: Premium widerrufen'),
                  ),
                ],
              ],
            ),
        ],
      ),
      body: FutureBuilder<List<Fang>>(
        future: _faenge,
        builder: (context, snap) {
          final faenge = snap.data ?? const <Fang>[];
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              ListenableBuilder(
                listenable: profilRahmen,
                builder: (context, _) =>
                    RahmenProfilbild(widget.uid, eigenes: ich == widget.uid),
              ),
              Text(
                '${tr(at(widget.name))}${premiumSichtbar(widget.uid) ? ' ⭐' : ''}',
                style: text.headlineSmall,
                textAlign: TextAlign.center,
              ),
              FutureBuilder(
                future: _info,
                builder: (context, i) {
                  final info = i.data;
                  if (info == null) return const SizedBox.shrink();
                  return Text(
                    tr(
                      [
                        if (info.verein.isNotEmpty) '🎣 ${info.verein}',
                        if (info.seit != null)
                          'dabei seit ${info.seit!.month}/${info.seit!.year}',
                      ].join(' · '),
                    ),
                    textAlign: TextAlign.center,
                    style: text.bodySmall,
                  );
                },
              ),
              const SizedBox(height: 12),
              if (fremd && !blockiert) _FreundKnopf(this),
              const SizedBox(height: 12),
              if (blockiert)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: T(
                    'Du hast diese Person blockiert.',
                    textAlign: TextAlign.center,
                  ),
                )
              else if (snap.connectionState != ConnectionState.done)
                const Center(child: CircularProgressIndicator())
              else ...[
                _ProfilStatistik(faenge),
                const SizedBox(height: 8),
                Text(
                  trx('Geteilte Fänge ({})', [faenge.length]),
                  style: text.titleMedium,
                ),
                const SizedBox(height: 4),
                if (faenge.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: T(
                      'Noch keine geteilten Fänge.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final f in faenge)
                  FangKarte(
                    f,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => KommentareScreen(f)),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Freundschaft: Anfrage senden, zurückziehen, annehmen oder Freund entfernen.
class _FreundKnopf extends StatelessWidget {
  const _FreundKnopf(this.s);

  final _ProfilScreenState s;

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context)!;
    final ich = konto.uid!;
    final andere = s.widget.uid;
    final name = s.widget.name;
    return StreamBuilder<Map<String, String>>(
      stream: s._freunde,
      builder: (context, f) {
        if (f.data?.containsKey(andere) ?? false) {
          return Center(
            child: OutlinedButton.icon(
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(trx('{} als Freund entfernen?', [at(name)])),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const T('Abbrechen'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const T('Entfernen'),
                      ),
                    ],
                  ),
                );
                if (ok == true) await fangDienst.freundEntfernen(ich, andere);
              },
              icon: const Icon(Icons.how_to_reg),
              label: const T('Freunde ✓'),
            ),
          );
        }
        return StreamBuilder<Map<String, String>>(
          stream: s._anMich,
          builder: (context, a) {
            if (a.data?.containsKey(andere) ?? false) {
              return Center(
                child: FilledButton.icon(
                  onPressed: () => fangDienst.anfrageAnnehmen(
                    ich,
                    konto.name ?? '',
                    andere,
                    name,
                  ),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const T('Anfrage annehmen'),
                ),
              );
            }
            return StreamBuilder<bool>(
              stream: s._gesendet,
              builder: (context, g) {
                if (g.data ?? false) {
                  return Center(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          fangDienst.anfrageZurueckziehen(ich, andere),
                      icon: const Icon(Icons.hourglass_top),
                      label: const T('Anfrage gesendet – zurückziehen'),
                    ),
                  );
                }
                return Center(
                  child: FilledButton.icon(
                    onPressed: () async {
                      try {
                        await fangDienst.anfrageSenden(
                          ich,
                          konto.name ?? '',
                          andere,
                        );
                        if (context.mounted) {
                          meldung(context, 'Freundschaftsanfrage geschickt.');
                        }
                      } catch (_) {
                        if (context.mounted) {
                          meldung(context, 'Senden fehlgeschlagen.');
                        }
                      }
                    },
                    icon: const Icon(Icons.person_add),
                    label: const T('Freundschaftsanfrage senden'),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _ProfilStatistik extends StatelessWidget {
  const _ProfilStatistik(this.faenge);

  final List<Fang> faenge;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final arten = <String, int>{};
    final gewaesser = <String, int>{};
    var petri = 0;
    Fang? groesster;
    for (final f in faenge) {
      arten[f.fischId] = (arten[f.fischId] ?? 0) + 1;
      if (f.gewaesser.isNotEmpty) {
        gewaesser[f.gewaesser] = (gewaesser[f.gewaesser] ?? 0) + 1;
      }
      petri += f.petriHeil.length;
      if (f.laengeCm != null &&
          (groesster == null || f.laengeCm! > groesster.laengeCm!)) {
        groesster = f;
      }
    }
    String? top(Map<String, int> m) => m.isEmpty
        ? null
        : (m.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key;
    final lieblingsfisch = top(arten);
    final lieblingsgewaesser = top(gewaesser);
    final zurueck = faenge.where((f) => f.zurueckgesetzt).length;
    final abzeichen = [
      ...alleAbzeichen.where((a) => a.erreicht(faenge)),
      if (funktionAn('saison_events'))
        for (final e in eventAbzeichen(fernKonfig.daten.events, faenge))
          Abzeichen(e.abzeichen, e.titel,
              'Saison-Event ${datumText(e.von)} – ${datumText(e.bis)}',
              (_) => true),
    ];

    Widget zahl(String wert, String label) => Expanded(
      child: Column(
        children: [
          T(wert, style: text.titleLarge, textAlign: TextAlign.center),
          T(label, style: text.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Titel('📊 Statistik'),
            const SizedBox(height: 8),
            Row(
              children: [
                zahl('${faenge.length}', 'Fänge'),
                zahl('${arten.length}', 'Arten'),
                zahl('$petri', 'Petri Heil'),
                zahl('$zurueck', 'Zurückgesetzt'),
              ],
            ),
            const Divider(),
            if (groesster != null)
              Text(
                trx('🏆 Größter Fang: {} mit {} cm', [
                  fischById(groesster.fischId)?.name ?? '',
                  groesster.laengeCm!.toStringAsFixed(0),
                ]),
              ),
            if (lieblingsfisch != null)
              Text(
                trx('🐟 Lieblingsfisch: {} ({}×)', [
                  fischById(lieblingsfisch)?.name ?? lieblingsfisch,
                  arten[lieblingsfisch],
                ]),
              ),
            if (lieblingsgewaesser != null)
              Text(trx('📍 Lieblingsgewässer: {}', [lieblingsgewaesser])),
            if (abzeichen.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                trx('🏅 Abzeichen ({})', [abzeichen.length]),
                style: text.labelLarge,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final a in abzeichen)
                    Tooltip(
                      message: '${a.name}: ${tr(a.beschreibung)}',
                      child: Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text('${a.icon} ${a.name}'),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            T('Nur aus öffentlich geteilten Fängen.', style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Titel der Top 10 (nur mit Schalter „profilrahmen“).
RahmenTitel? rahmenSichtbar(String uid) =>
    uid.isEmpty || !funktionAn('profilrahmen') ? null : profilRahmen.von(uid);

String rahmenEmoji(RahmenTitel r) => switch (r.platz) {
      1 => '👑',
      _ when r.emoji.isNotEmpty => r.emoji,
      _ => '🏅',
    };

Color rahmenFarbe(RahmenArt a) => switch (a) {
      RahmenArt.gold => const Color(0xFFD4A017),
      RahmenArt.silber => const Color(0xFF9EA7B0),
      RahmenArt.bronze => const Color(0xFFB87333),
    };

/// Profilbild – für die Top 10 des letzten Monats mit Rahmen und Titel,
/// für Platz 1–3 zusätzlich mit goldenem Abzeichen.
class RahmenProfilbild extends StatelessWidget {
  const RahmenProfilbild(this.uid, {super.key, this.eigenes = false});

  final String uid;
  final bool eigenes;

  @override
  Widget build(BuildContext context) {
    final r = rahmenSichtbar(uid);
    if (r == null) return const Icon(Icons.account_circle, size: 80);
    final farbe = rahmenFarbe(r.art);
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [
                  farbe,
                  Color.lerp(farbe, Colors.white, 0.6)!,
                  farbe,
                  Color.lerp(farbe, Colors.black, 0.2)!,
                  farbe,
                ]),
                boxShadow: [
                  BoxShadow(color: farbe.withValues(alpha: 0.5), blurRadius: 10),
                ],
              ),
              child: CircleAvatar(
                radius: 38,
                backgroundColor: Theme.of(context).colorScheme.surface,
                child: const Icon(Icons.person, size: 56),
              ),
            ),
            Text(rahmenEmoji(r), style: const TextStyle(fontSize: 26)),
          ],
        ),
        const SizedBox(height: 4),
        Chip(
          visualDensity: VisualDensity.compact,
          side: BorderSide(color: farbe, width: 1.5),
          label: Text('${rahmenEmoji(r)} ${tr(r.titel)} · '
              '${trx('Platz {}', [r.platz])}'),
        ),
        if (r.golden)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                  colors: [Color(0xFFFFE082), Color(0xFFD4A017)]),
            ),
            child: const T('✨ Goldenes Abzeichen',
                style: TextStyle(color: Colors.black,
                    fontWeight: FontWeight.w600)),
          ),
        if (eigenes)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: T(
              r.golden
                  ? 'Dein Rahmen und Titel gelten bis zur nächsten '
                      'Monatswertung. Das goldene Abzeichen ersetzt das '
                      'goldene App-Symbol – ein eigenes App-Symbol gibt es '
                      '(noch) nicht.'
                  : 'Dein Rahmen und Titel gelten bis zur nächsten '
                      'Monatswertung.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ),
      ],
    );
  }
}

/// ⭐ neben dem Namen, wenn die Person Premium hat und das Abzeichen an ist.
bool premiumSichtbar(String uid) =>
    uid.isNotEmpty &&
    funktionAn('premium_abzeichen') &&
    premiumAbzeichen.hat(uid);
