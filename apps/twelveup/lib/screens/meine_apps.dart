import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n/sprache.dart';
import '../konfig/werte.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import '../widgets/chat.dart';
import '../widgets/effekte.dart';
import '../widgets/gemeinsam.dart';
import 'app_werkzeuge.dart';
import 'listen.dart';

class MeineAppsScreen extends StatelessWidget {
  const MeineAppsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Meine Apps'))),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AppEintragenScreen()),
        ),
        icon: const Icon(Icons.add),
        label: Text(tr('App eintragen')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          Text(
            tr('Gleichzeitig: {n} von {m} Apps', {
              'n': d.meineApps.where((a) => !a.produktionszugang).length,
              'm': d.maxEigeneApps,
            }),
          ),
          if (d.meineApps.isEmpty) Leer(tr('Noch keine App eingetragen.')),
          for (final a in d.meineApps)
            Card(
              child: ListTile(
                leading: AppSymbol(a),
                title: Text(a.name),
                subtitle: Text(a.paket),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MeineAppScreen(appId: a.id),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Holt den Paketnamen aus einem Play-Store-Link (oder nimmt ihn direkt).
String paketAusLink(String text) {
  final t = text.trim();
  final m = RegExp(r'id=([\w.]+)').firstMatch(t);
  return m != null ? m[1]! : t;
}

class AppEintragenScreen extends StatefulWidget {
  const AppEintragenScreen({super.key, this.fuerGruppe = false});

  /// Aus dem Gruppen-Beitritt geöffnet: danach direkt weiter zur Gruppe.
  final bool fuerGruppe;

  @override
  State<AppEintragenScreen> createState() => _AppEintragenScreenState();
}

class _AppEintragenScreenState extends State<AppEintragenScreen> {
  final _name = TextEditingController();
  final _paket = TextEditingController();
  final _beschreibung = TextEditingController();
  final _wasTesten = TextEditingController();
  var _kategorie = Kategorie.sonstiges;
  var _sprache = 'en';
  var _bleibt = false;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(tr('App eintragen'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            maxLength: 40,
            decoration: InputDecoration(labelText: tr('Name der App')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _paket,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: tr('Play-Store-Link'),
              hintText: 'https://play.google.com/store/apps/details?id=…',
              helperText: tr('Einfach den Link deiner App einfügen.'),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<Kategorie>(
            initialValue: _kategorie,
            decoration: InputDecoration(labelText: tr('Kategorie')),
            items: [
              for (final k in Kategorie.values)
                DropdownMenuItem(value: k, child: Text(tr(k.titel))),
            ],
            onChanged: (k) => setState(() => _kategorie = k!),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _sprache,
            decoration: InputDecoration(labelText: tr('Sprache der App')),
            items: [
              for (final e in sprachNamen.entries)
                DropdownMenuItem(value: e.key, child: Text(tr(e.value))),
            ],
            onChanged: (s) => setState(() => _sprache = s!),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr('Soll installiert bleiben')),
            subtitle: Text(tr('Für Apps, die man länger behalten soll.')),
            value: _bleibt,
            onChanged: (v) => setState(() => _bleibt = v),
          ),
          TextField(
            controller: _beschreibung,
            maxLines: 3,
            maxLength: 400,
            decoration: InputDecoration(labelText: tr('Kurze Beschreibung')),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _wasTesten,
            maxLines: 3,
            maxLength: 400,
            decoration: InputDecoration(
              labelText: tr('Was sollen Tester ausprobieren?'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                tr(
                  'Wichtig: Trag in der Play Console beim geschlossenen Test die Google Group von TwelveUp als Tester ein. Dann reicht für alle der Play-Store-Link.',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              if (_name.text.trim().isEmpty) {
                hinweis(context, tr('Bitte einen Namen eingeben.'));
                return;
              }
              final f = d.appEintragen(
                name: _name.text.trim(),
                paket: paketAusLink(_paket.text),
                kategorie: _kategorie,
                sprache: _sprache,
                bleibtInstalliert: _bleibt,
                beschreibung: _beschreibung.text,
                wasTesten: _wasTesten.text,
              );
              if (fehler(context, f)) return;
              final neu = d.meineApps.last;
              Navigator.pop(context, neu);
              if (!widget.fuerGruppe) {
                hinweis(
                  context,
                  tr(
                    'App eingetragen. Zahl jetzt Guthaben ein oder tritt einem Schwarm bei.',
                  ),
                );
              }
            },
            child: Text(tr('Eintragen')),
          ),
        ],
      ),
    );
  }
}

/// Eigene App: Statistik, Guthaben, Feedback, Meldungen.
class MeineAppScreen extends StatelessWidget {
  const MeineAppScreen({super.key, required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId];
    if (a == null || a.entfernt) {
      return Scaffold(appBar: AppBar(), body: Leer(tr('App nicht gefunden.')));
    }
    Gruppe? gruppe;
    for (final g in d.gruppen.values) {
      if (g.mitglieder.any((m) => m.appId == a.id) &&
          g.phase != GruppenPhase.fertig) {
        gruppe = g;
      }
    }
    final gruppenTester = gruppe == null ? 0 : gruppe.aktive.length - 1;
    final fest = gruppenTester + a.sechzehnTester.length;
    final heuteAktiv = a.verlauf[d.heute - 1] ?? 0;
    return Scaffold(
      appBar: AppBar(title: Text(a.name)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (a.pausiert)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.pause_circle_outline),
                title: Text(tr('Pausiert: mehrere Meldungen')),
                subtitle: Text(
                  tr(
                    'Repariere die App und gib sie wieder frei. Nach {n} Pausen fliegt sie raus.',
                    {'n': Werte.pausenBisRauswurf},
                  ),
                ),
                trailing: TextButton(
                  onPressed: () => d.wiederFreigeben(a),
                  child: Text(tr('Repariert')),
                ),
              ),
            ),
          if (a.produktionszugang)
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.celebration_outlined),
                title: Text(tr('Produktionszugang erhalten')),
              ),
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _Zahl(tr('Feste Tester'), '$fest', ziel: tr('Ziel 12')),
              _Zahl(tr('Aktiv gestern'), '$heuteAktiv'),
              _Zahl(tr('Schnelltests'), '${a.schnellTests}'),
              if (gruppe != null)
                _Zahl(
                  tr('Schwarm'),
                  tr('Tag {x}', {'x': d.gruppenTag(gruppe)}),
                  ziel: tr('von 16'),
                ),
            ],
          ),
          if (fest < 12 && !a.produktionszugang)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                tr('Achtung: unter 12 festen Testern.'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          Titel(tr('Tester pro Tag')),
          _Verlauf(a.verlauf),
          if (fest >= 12 && !a.produktionszugang)
            Card(
              child: ListTile(
                leading: const Icon(Icons.verified_outlined),
                title: Text(tr('Bereit für den Antrag?')),
                subtitle: Text(
                  tr(
                    'Nach 14 Tagen mit 12 Testern kannst du in der Play Console den Produktionszugang beantragen.',
                  ),
                ),
              ),
            ),
          Titel(tr('Guthaben')),
          _GuthabenKarte(a: a, schnell: true),
          _GuthabenKarte(a: a, schnell: false),
          Titel(tr('Feedback ({n})', {'n': a.feedback.length})),
          if (a.feedback.isEmpty) Leer(tr('Noch kein Feedback.')),
          for (final f in a.feedback.reversed.take(30))
            Card(
              child: ListTile(
                leading: Avatar(d.profile[f.vonId], groesse: 30),
                title: Text(f.text),
                subtitle: Text(profilName(d, f.vonId)),
              ),
            ),
          if (a.meldungen.isNotEmpty) ...[
            Titel(tr('Meldungen')),
            for (final m in a.meldungen.reversed)
              ListTile(
                leading: Icon(m.erledigt ? Icons.check : Icons.flag_outlined),
                title: Text(tr(m.grund.titel)),
                subtitle: m.text.isEmpty ? null : Text(m.text),
              ),
          ],
          AppWerkzeuge(a: a),
          Titel(tr('Austausch')),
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
          Titel(tr('Antrag auf Produktionszugang')),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => _AntragScreen(appId: a.id),
              ),
            ),
            icon: const Icon(Icons.description_outlined),
            label: Text(tr('Antwort-Vorlagen')),
          ),
          const SizedBox(height: 8),
          if (!a.produktionszugang)
            FilledButton.icon(
              onPressed: () async {
                if (await bestaetigen(
                  context,
                  tr('Produktionszugang erhalten?'),
                  tr(
                    'Die App verschwindet aus allen Listen und du bekommst dein Guthaben zurück.',
                  ),
                )) {
                  d.produktionszugang(a);
                  if (context.mounted) await startparty(context, a);
                }
              },
              icon: const Icon(Icons.celebration_outlined),
              label: Text(tr('Ich habe den Produktionszugang')),
            ),
          TextButton(
            onPressed: () async {
              if (await bestaetigen(
                context,
                tr('App entfernen?'),
                tr('Restliches Guthaben bekommst du zurück.'),
              )) {
                d.appEntfernen(a);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: Text(tr('App entfernen')),
          ),
        ],
      ),
    );
  }
}

class _Zahl extends StatelessWidget {
  const _Zahl(this.label, this.wert, {this.ziel});

  final String label;
  final String wert;
  final String? ziel;

  @override
  Widget build(BuildContext context) => Container(
    width: 150,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.outline,
            fontSize: 13,
          ),
        ),
        Text(
          wert,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (ziel != null) Text(ziel!, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}

/// Einfache Balken: Tester pro Tag, letzte 16 Tage.
class _Verlauf extends StatelessWidget {
  const _Verlauf(this.verlauf);

  final Map<int, int> verlauf;

  @override
  Widget build(BuildContext context) {
    if (verlauf.isEmpty) {
      return Leer(
        tr('Noch keine Daten. Sie kommen nach dem ersten Tag.'),
        icon: Icons.bar_chart,
      );
    }
    final tage = verlauf.keys.toList()..sort();
    final letzte = tage.length > 16 ? tage.sublist(tage.length - 16) : tage;
    final maxWert = max(16, letzte.map((t) => verlauf[t]!).reduce(max));
    final s = Theme.of(context).colorScheme;
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final t in letzte)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${verlauf[t]}', style: const TextStyle(fontSize: 11)),
                    Container(
                      height: 110 * verlauf[t]! / maxWert,
                      decoration: BoxDecoration(
                        color: verlauf[t]! >= 12 ? s.primary : s.error,
                        borderRadius: BorderRadius.circular(3),
                      ),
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

class _GuthabenKarte extends StatelessWidget {
  const _GuthabenKarte({required this.a, required this.schnell});

  final AppEintrag a;
  final bool schnell;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final guthaben = schnell ? a.schnellGuthaben : a.sechzehnGuthaben;
    final proTag = schnell
        ? Werte.schnelltestKostenProTag
        : Werte.sechzehnKostenProTag;
    final drin = schnell ? a.inSchnell : a.inSechzehn;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(schnell ? Icons.bolt : Icons.event_repeat),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    schnell ? tr('Schnelltest-Liste') : tr('16-Tage-Liste'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(drin ? tr('sichtbar') : tr('nicht sichtbar')),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              tr('{g} Punkte Guthaben · {k} pro Tag · reicht {t} Tage', {
                'g': guthaben,
                'k': proTag,
                't': guthaben ~/ proTag,
              }),
            ),
            if (!schnell)
              Text(
                tr(
                  'Bei 16 festen Testern verschwindet die App automatisch aus der Liste.',
                ),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.outline,
                  fontSize: 13,
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: a.produktionszugang || a.pausiert
                      ? null
                      : () async {
                          final n = await zahlDialog(
                            context,
                            tr('Guthaben einzahlen'),
                            vorschlag: proTag * 7,
                            hilfe: tr('Du hast {p} Punkte.', {
                              'p': d.ich.punkte,
                            }),
                          );
                          if (n != null && context.mounted) {
                            fehler(
                              context,
                              d.guthabenEinzahlen(
                                a,
                                schnell: schnell,
                                betrag: n,
                              ),
                            );
                          }
                        },
                  child: Text(tr('Einzahlen')),
                ),
                TextButton(
                  onPressed: guthaben == 0
                      ? null
                      : () => d.guthabenZurueck(a, schnell: schnell),
                  child: Text(tr('Zurückholen')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Vorlagen für die Fragen von Google beim Antrag auf Produktionszugang.
class _AntragScreen extends StatelessWidget {
  const _AntragScreen({required this.appId});

  final String appId;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final a = d.apps[appId]!;
    final feedback = a.feedback.map((f) => '- ${f.text}').take(8).join('\n');
    final vorlagen = [
      (
        tr('Wie hast du Tester gefunden?'),
        tr(
          'Ich habe Tester über TwelveUp gefunden, eine Community, in der Android-Entwickler ihre Apps gegenseitig testen. Die Tester haben die App 16 Tage lang täglich genutzt.',
        ),
      ),
      (
        tr('Wie einfach war es, Tester zu finden?'),
        tr(
          'Mit einer festen Testgruppe ging es gut, die Gruppe hat sich innerhalb weniger Tage gefüllt.',
        ),
      ),
      (
        tr('Wie haben die Tester die App genutzt?'),
        tr('Die Tester haben jeden Tag die Hauptfunktionen ausprobiert: {w}', {
          'w': a.wasTesten.isEmpty ? '…' : a.wasTesten,
        }),
      ),
      (
        tr('Welches Feedback hast du bekommen?'),
        feedback.isEmpty ? tr('Noch kein Feedback gesammelt.') : feedback,
      ),
      (
        tr('Was hast du aufgrund des Feedbacks geändert?'),
        tr(
          'Ich habe die gemeldeten Fehler behoben und … (hier eigene Änderungen ergänzen).',
        ),
      ),
      (
        tr('Für wen ist die App?'),
        a.beschreibung.isEmpty ? '…' : a.beschreibung,
      ),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(tr('Antwort-Vorlagen'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr(
              'Google stellt beim Antrag ein paar Fragen. Diese Vorlagen helfen dir, pass sie aber an deine App an.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          for (final (frage, antwort) in vorlagen)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      frage,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(antwort),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: antwort));
                          hinweis(context, tr('Kopiert'));
                        },
                        icon: const Icon(Icons.copy, size: 18),
                        label: Text(tr('Kopieren')),
                      ),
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

/// Startparty: Konfetti, wenn eine App den Produktionszugang bekommt.
Future<void> startparty(BuildContext context, AppEintrag a) => showDialog<void>(
  context: context,
  builder: (context) => Dialog(
    clipBehavior: Clip.antiAlias,
    child: SizedBox(
      height: 320,
      child: EffektHintergrund(
        art: 'konfetti',
        farbe: Theme.of(context).colorScheme.primary,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppSymbol(a, groesse: 84),
              const SizedBox(height: 14),
              Text(
                tr('{n} ist ausgeflogen!', {'n': a.name}),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                tr(
                  'Glückwunsch zum Produktionszugang! Als Geschenk ist deine App einen Tag im Schaufenster.',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('Juhu!')),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
