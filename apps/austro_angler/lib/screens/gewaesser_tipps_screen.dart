import 'package:flutter/material.dart';

import '../i18n/sprache.dart';
import '../main.dart';
import '../models/fang.dart';
import '../models/gewaesser.dart';
import '../services/fang_dienst.dart';
import '../services/fern_konfig.dart';
import '../services/gewaesser_tipps.dart';
import 'profil_screen.dart';
import 'widgets.dart';

/// Tipps anderer Angler zu einem Gewässer – nur freigegebene sind sichtbar,
/// eigene zusätzlich mit Status.
class GewaesserTippsKarte extends StatefulWidget {
  const GewaesserTippsKarte(this.g, {super.key});

  final Gewaesser g;

  @override
  State<GewaesserTippsKarte> createState() => _GewaesserTippsKarteState();
}

class _GewaesserTippsKarteState extends State<GewaesserTippsKarte> {
  late final _freigegeben = gewaesserTipps.freigegeben(widget.g.id);
  Stream<List<GewaesserTipp>>? _eigene;

  Future<void> _schreiben() async {
    final konto = KontoScope.of(context);
    if (konto?.uid == null || !(konto?.angemeldet ?? false)) {
      return meldung(context, 'Bitte zuerst anmelden.');
    }
    // Nur wer hier schon gefangen hat, darf einen Tipp schreiben.
    Fang? nachweis;
    try {
      final faenge = await fangDienst
          .meineFaenge(konto!.uid!)
          .first
          .timeout(const Duration(seconds: 10));
      nachweis = fangAmGewaesser(faenge, widget.g.name);
    } catch (_) {}
    if (!mounted) return;
    if (nachweis == null) {
      return meldung(
          context,
          'Tipps schreiben kann, wer hier schon einen Fang eingetragen hat '
          '(Gewässer im Fang genau so benannt).');
    }
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const _TippDialog(),
    );
    if (text == null || !mounted) return;
    try {
      await gewaesserTipps.senden(
        uid: konto!.uid!,
        nutzerName: konto.name ?? '',
        gewaesserId: widget.g.id,
        gewaesserName: widget.g.name,
        text: text,
        nachweis: nachweis,
      );
      if (mounted) {
        meldung(context, 'Danke! Dein Tipp wird geprüft und dann angezeigt.');
      }
    } catch (e) {
      if (mounted) meldung(context, trx('Senden fehlgeschlagen: {}', [e]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    final uid = konto?.uid;
    if (uid != null) _eigene ??= gewaesserTipps.eigene(uid, widget.g.id);
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Titel('💬 Tipps von Anglern'),
            const SizedBox(height: 4),
            StreamBuilder<List<GewaesserTipp>>(
              stream: _freigegeben,
              builder: (context, snap) {
                final tipps = [
                  for (final t in snap.data ?? const <GewaesserTipp>[])
                    if (!(konto?.istBlockiert(t.uid) ?? false)) t,
                ];
                if (tipps.isEmpty) {
                  return T('Noch keine Tipps – schreib den ersten!',
                      style: text.bodySmall);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final t in tipps) ...[
                      Text(t.text),
                      NutzerLink(t.uid, t.nutzerName, vorsatz: tr('von ')),
                      const Divider(),
                    ],
                  ],
                );
              },
            ),
            if (_eigene != null)
              StreamBuilder<List<GewaesserTipp>>(
                stream: _eigene,
                builder: (context, snap) {
                  final eigene = [
                    for (final t in snap.data ?? const <GewaesserTipp>[])
                      if (t.status != TippStatus.freigegeben) t,
                  ];
                  if (eigene.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      T('Deine Tipps', style: text.labelLarge),
                      for (final t in eigene)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Text(t.status.symbol),
                          title: Text(t.text),
                          subtitle: T(t.status.text),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => gewaesserTipps.loeschen(t.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _schreiben,
                icon: const Icon(Icons.add_comment_outlined),
                label: const T('Tipp schreiben'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TippDialog extends StatefulWidget {
  const _TippDialog();

  @override
  State<_TippDialog> createState() => _TippDialogState();
}

class _TippDialogState extends State<_TippDialog> {
  final _text = TextEditingController();

  /// Ab 1.7: Art des Eintrags, steht vorne im Text.
  String _art = '';
  String? _fehler;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const T('Tipp zum Gewässer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const HinweisKarte(
              'Bitte keine Hotspots verraten – keine genauen Stellen oder '
              'Koordinaten. Gut sind z. B. Parkplatz, Zugang, Köder, '
              'Jahreszeit oder Regeln vor Ort. Der Tipp wird vor dem '
              'Anzeigen geprüft.',
              icon: Icons.privacy_tip_outlined,
            ),
            const SizedBox(height: 8),
            if (funktionAn('gewaesser_seite'))
              Wrap(
                spacing: 6,
                children: [
                  for (final (wert, titel) in const [
                    ('', '💬 Tipp'),
                    ('🅿️ Parkplatz: ', '🅿️ Parkplatz'),
                    ('🚶 Zustieg: ', '🚶 Zustieg'),
                  ])
                    ChoiceChip(
                      label: T(titel),
                      selected: _art == wert,
                      onSelected: (_) => setState(() => _art = wert),
                    ),
                ],
              ),
            TextField(
              controller: _text,
              maxLength: tippMaxLaenge - _art.length,
              minLines: 3,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: tr('Dein Tipp'),
                errorText: _fehler == null ? null : tr(_fehler!),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const T('Abbrechen'),
          ),
          FilledButton(
            onPressed: () {
              final f = tippFehler(_text.text);
              if (f != null) return setState(() => _fehler = f);
              Navigator.pop(context, _text.text.trim());
            },
            child: const T('Senden'),
          ),
        ],
      );
}

/// Admin: Tipps prüfen (offen → freigegeben oder abgelehnt).
class GewaesserTippsAdminScreen extends StatefulWidget {
  const GewaesserTippsAdminScreen({super.key});

  @override
  State<GewaesserTippsAdminScreen> createState() =>
      _GewaesserTippsAdminScreenState();
}

class _GewaesserTippsAdminScreenState extends State<GewaesserTippsAdminScreen> {
  TippStatus _status = TippStatus.offen;
  late Stream<List<GewaesserTipp>> _stream = gewaesserTipps.nachStatus(_status);

  Future<void> _setzen(GewaesserTipp t, TippStatus s) async {
    try {
      await gewaesserTipps.statusSetzen(t.id, s);
    } catch (e) {
      if (mounted) meldung(context, 'Fehler: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gewässer-Tipps prüfen')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: SegmentedButton<TippStatus>(
              showSelectedIcon: false,
              segments: [
                for (final s in TippStatus.values)
                  ButtonSegment(value: s, label: Text('${s.symbol} ${s.name}')),
              ],
              selected: {_status},
              onSelectionChanged: (s) => setState(() {
                _status = s.first;
                _stream = gewaesserTipps.nachStatus(_status);
              }),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<GewaesserTipp>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(child: Text('Fehler: ${snap.error}'));
                }
                final tipps = snap.data;
                if (tipps == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (tipps.isEmpty) {
                  return const Center(child: Text('Keine Tipps.'));
                }
                return ListView(
                  padding: const EdgeInsets.all(8),
                  children: [
                    for (final t in tipps)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.gewaesserName,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              const SizedBox(height: 4),
                              Text(t.text),
                              NutzerLink(t.uid, t.nutzerName, vorsatz: 'von '),
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (t.status != TippStatus.freigegeben)
                                    FilledButton.tonal(
                                      onPressed: () =>
                                          _setzen(t, TippStatus.freigegeben),
                                      child: const Text('✅ Freigeben'),
                                    ),
                                  if (t.status != TippStatus.abgelehnt)
                                    OutlinedButton(
                                      onPressed: () =>
                                          _setzen(t, TippStatus.abgelehnt),
                                      child: const Text('✖ Ablehnen'),
                                    ),
                                  TextButton(
                                    onPressed: () async {
                                      if (await loeschenBestaetigen(
                                          context, 'Tipp')) {
                                        await gewaesserTipps.loeschen(t.id);
                                      }
                                    },
                                    child: const Text('Löschen'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
