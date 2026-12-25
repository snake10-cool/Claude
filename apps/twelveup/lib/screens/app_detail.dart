import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../widgets/chat.dart';
import '../widgets/gemeinsam.dart';
import 'app_werkzeuge.dart';
import 'ausgeflogen.dart';
import 'entdecken.dart';
import 'listen.dart';
import 'meine_apps.dart';

/// Eine fremde App: testen, eintragen, melden, Feedback, Chat.
class AppDetailScreen extends StatelessWidget {
  const AppDetailScreen({super.key, required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId];
    if (a == null) {
      return Scaffold(appBar: AppBar(), body: Leer(tr('App nicht gefunden.')));
    }
    final besitzer = d.profile[a.besitzerId];
    final schnellLaeuft =
        d.schnellOffen.contains(a.id) && !d.schnellErledigt.contains(a.id);
    final schnellFertig = d.schnellErledigt.contains(a.id);
    final teilnahme = d.meineSechzehnTeilnahme(a.id);
    final min = d.heuteGetestet[a.id] ?? 0;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          if (a.besitzerId == Daten.ichId)
            IconButton(
              tooltip: tr('Meine App verwalten'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MeineAppScreen(appId: a.id),
                ),
              ),
              icon: const Icon(Icons.tune),
            )
          else
            IconButton(
              tooltip: tr('App melden'),
              onPressed: () => meldenDialog(context, a),
              icon: const Icon(Icons.flag_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          SeitenKopf(
            gestaltung: a.gestaltung,
            bild: AppSymbol(a, groesse: 80),
            titel: a.name,
            untertitel:
                '${tr(a.kategorie.titel)} · ${tr(sprachNamen[a.sprache] ?? a.sprache)}${a.produktionszugang ? ' · ${tr('im Store')}' : ''}',
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: besitzer == null
                      ? null
                      : () => oeffneProfil(context, besitzer.id),
                  child: Row(
                    children: [
                      Avatar(besitzer, groesse: 28, mitRahmen: true),
                      const SizedBox(width: 8),
                      Text(
                        besitzer?.name ?? '?',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (besitzer?.pro ?? false) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.workspace_premium, size: 16),
                      ],
                      const Spacer(),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
                if (a.beschreibung.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(a.beschreibung),
                ],
                if (a.wasTesten.isNotEmpty) ...[
                  Titel(tr('Was getestet werden soll')),
                  Text(a.wasTesten),
                ],
                if (a.bleibtInstalliert)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Chip(
                      avatar: const Icon(Icons.push_pin_outlined, size: 18),
                      label: Text(tr('Soll installiert bleiben')),
                    ),
                  ),
                Titel(tr('Testen')),
                Text(
                  tr(
                    'Du bist in der TwelveUp-Gruppe bei Google, also reicht der Play-Store-Link. Heute getestet: {m} Min.',
                    {'m': min},
                  ),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 10),
                if (a.inSchnell || schnellLaeuft || schnellFertig)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.bolt),
                      title: Text(tr('Schnelltest')),
                      subtitle: Text(
                        schnellFertig
                            ? tr('Erledigt, {p} Punkte bekommen.', {
                                'p': Werte.schnelltestPunkte,
                              })
                            : tr('{m} Minuten testen: {p} Punkte', {
                                'm': Werte.schnelltestMinuten,
                                'p': Werte.schnelltestPunkte,
                              }),
                      ),
                      trailing: schnellFertig
                          ? const Icon(Icons.check_circle)
                          : FilledButton(
                              onPressed: () {
                                d.schnelltestStarten(a);
                                playOeffnen(context, a);
                              },
                              child: Text(
                                schnellLaeuft ? tr('Öffnen') : tr('Starten'),
                              ),
                            ),
                    ),
                  ),
                if (a.inSechzehn || teilnahme != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.event_repeat),
                      title: Text(tr('16 Tage testen')),
                      subtitle: Text(
                        teilnahme == null
                            ? tr('{p} Punkte pro Tag, {b} Bonus am Ende', {
                                'p': Werte.sechzehnPunkteProTag,
                                'b': Werte.sechzehnBonusDurchhalten,
                              })
                            : tr('Tag {x} von 16 · Strikes: {s}', {
                                'x': (d.heute - teilnahme.startTag + 1).clamp(
                                  1,
                                  16,
                                ),
                                's': teilnahme.strikes,
                              }),
                      ),
                      trailing: teilnahme == null
                          ? FilledButton(
                              onPressed: () async {
                                if (fehler(context, d.sechzehnEintragen(a))) {
                                  return;
                                }
                                hinweis(
                                  context,
                                  tr('Eingetragen! Teste jetzt jeden Tag.'),
                                );
                                await playOeffnen(context, a);
                              },
                              child: Text(tr('Eintragen')),
                            )
                          : TextButton(
                              onPressed: () async {
                                if (await bestaetigen(
                                  context,
                                  tr('Aussteigen?'),
                                  tr('Das kostet {p} Punkte.', {
                                    'p': d.kosten(Werte.freiwilligAussteigen),
                                  }),
                                )) {
                                  d.sechzehnAustreten(a);
                                }
                              },
                              child: Text(tr('Aussteigen')),
                            ),
                    ),
                  ),
                if (!d.online)
                  Card(
                    color: Theme.of(context).colorScheme.surfaceContainerHigh,
                    child: ListTile(
                      leading: const Icon(Icons.science_outlined),
                      title: Text(tr('Demo: als getestet markieren')),
                      subtitle: Text(
                        tr(
                          'Ersetzt den echten Nutzungszugriff, solange die Apps erfunden sind.',
                        ),
                      ),
                      onTap: () => d.demoGetestet(a.id),
                    ),
                  ),
                BetaBereich(a: a),
                MithelfenBereich(a: a),
                Titel(tr('Feedback und Austausch')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _feedback(context, d, a.id),
                      icon: const Icon(Icons.rate_review_outlined),
                      label: Text(tr('Feedback geben')),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChatScreen(
                            titel: tr('Chat: {n}', {'n': a.name}),
                            nachrichten: a.chat,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.forum_outlined),
                      label: Text(tr('App-Chat')),
                    ),
                    if (a.besitzerId != Daten.ichId)
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChatScreen(
                              titel: besitzer?.name ?? '',
                              nachrichten: d.direktChat(a.besitzerId),
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.mail_outline),
                        label: Text(tr('Nachricht an Entwickler')),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => BugBoard(appId: a.id),
                        ),
                      ),
                      icon: const Icon(Icons.bug_report_outlined),
                      label: Text(
                        tr('Bug-Board ({n})', {
                          'n': a.bugs.where((b) => !b.behoben).length,
                        }),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => meldenDialog(context, a),
                      icon: const Icon(Icons.flag_outlined),
                      label: Text(tr('Melden')),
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

  Future<void> _feedback(BuildContext context, Daten d, String id) async {
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Feedback')),
        content: TextField(
          controller: c,
          maxLines: 5,
          maxLength: 1000,
          decoration: InputDecoration(hintText: tr('Was ist dir aufgefallen?')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Senden')),
          ),
        ],
      ),
    );
    final a = d.apps[id];
    if (ok == true && a != null) {
      d.feedbackGeben(a, c.text);
      if (context.mounted) hinweis(context, tr('Danke für dein Feedback!'));
    }
  }
}
