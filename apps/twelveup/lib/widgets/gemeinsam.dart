import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../dienste/daten.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../modelle/modelle.dart';

const _farben = [
  Color(0xFF1F7A5C),
  Color(0xFFFF8A3D),
  Color(0xFF3D6BFF),
  Color(0xFFC2416B),
  Color(0xFF7A4DD8),
  Color(0xFF0E9AA7),
  Color(0xFFB98B00),
  Color(0xFF5B6770),
];

/// Rundes Profilbild mit Anfangsbuchstaben.
class Avatar extends StatelessWidget {
  const Avatar(this.profil, {super.key, this.groesse = 36});

  final Profil? profil;
  final double groesse;

  @override
  Widget build(BuildContext context) {
    final p = profil;
    final f = _farben[(p?.farbe ?? 7) % _farben.length];
    return CircleAvatar(
      radius: groesse / 2,
      backgroundColor: f,
      child: Text(
        (p?.name.isNotEmpty ?? false)
            ? p!.name.characters.first.toUpperCase()
            : '?',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: groesse * .42,
        ),
      ),
    );
  }
}

/// App-Symbol: Kreis mit Anfangsbuchstaben der App.
class AppSymbol extends StatelessWidget {
  const AppSymbol(this.app, {super.key, this.groesse = 44});

  final AppEintrag app;
  final double groesse;

  @override
  Widget build(BuildContext context) {
    final f = _farben[app.name.hashCode.abs() % _farben.length];
    return Container(
      width: groesse,
      height: groesse,
      decoration: BoxDecoration(
        color: f,
        borderRadius: BorderRadius.circular(groesse * .26),
      ),
      alignment: Alignment.center,
      child: Text(
        app.name.isEmpty ? '?' : app.name.characters.first.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: groesse * .45,
        ),
      ),
    );
  }
}

class PunkteChip extends StatelessWidget {
  const PunkteChip(this.punkte, {super.key});

  final int punkte;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: s.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.toll, size: 18, color: s.onPrimaryContainer),
          const SizedBox(width: 6),
          Text(
            '$punkte',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: s.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

void hinweis(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Zeigt einen Fehlertext (übersetzt) oder nichts.
bool fehler(BuildContext context, String? f) {
  if (f == null) return false;
  hinweis(context, tr(f));
  return true;
}

Future<void> playOeffnen(BuildContext context, AppEintrag a) async {
  final ok = await launchUrl(
    Uri.parse(a.playLink),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) {
    hinweis(context, tr('Play Store konnte nicht geöffnet werden.'));
  }
}

Future<void> meldenDialog(BuildContext context, AppEintrag a) async {
  final daten = DatenScope.of(context);
  var grund = MeldeGrund.nichtAuffindbar;
  final text = TextEditingController();
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(tr('App melden')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioGroup<MeldeGrund>(
                groupValue: grund,
                onChanged: (g) => setState(() => grund = g!),
                child: Column(
                  children: [
                    for (final g in MeldeGrund.values)
                      RadioListTile<MeldeGrund>(
                        value: g,
                        title: Text(tr(g.titel)),
                        contentPadding: EdgeInsets.zero,
                      ),
                  ],
                ),
              ),
              TextField(
                controller: text,
                maxLength: 300,
                decoration: InputDecoration(
                  labelText: tr('Was ist passiert? (freiwillig)'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Melden')),
          ),
        ],
      ),
    ),
  );
  if (ok == true) {
    daten.melden(a, grund, text.text);
    if (context.mounted) {
      hinweis(context, tr('Danke! Ab 3 Meldungen wird die App pausiert.'));
    }
  }
}

/// Fragt nach einer Zahl (z. B. Guthaben).
Future<int?> zahlDialog(
  BuildContext context,
  String titel, {
  int vorschlag = 0,
  String? hilfe,
}) async {
  final c = TextEditingController(text: vorschlag > 0 ? '$vorschlag' : '');
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(titel),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(helperText: hilfe, helperMaxLines: 3),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Abbrechen')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            int.tryParse(c.text.replaceAll(RegExp(r'\D'), '')),
          ),
          child: Text(tr('OK')),
        ),
      ],
    ),
  );
}

Future<bool> bestaetigen(
  BuildContext context,
  String titel,
  String text,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titel),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Abbrechen')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Ja')),
          ),
        ],
      ),
    ) ??
    false;

/// Überschrift für Abschnitte.
class Titel extends StatelessWidget {
  const Titel(this.text, {super.key, this.rechts});

  final String text;
  final Widget? rechts;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 18, 0, 6),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        ?rechts,
      ],
    ),
  );
}

/// Leerer Zustand mit kurzer Erklärung.
class Leer extends StatelessWidget {
  const Leer(this.text, {super.key, this.icon = Icons.inbox_outlined});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Column(
      children: [
        Icon(icon, size: 40, color: Theme.of(context).colorScheme.outline),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.outline),
        ),
      ],
    ),
  );
}

String profilName(Daten d, String id) =>
    id == Daten.ichId ? tr('Du') : (d.profile[id]?.name ?? '?');
