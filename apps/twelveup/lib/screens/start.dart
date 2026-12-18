import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../dienste/nutzung.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import 'gruppen.dart';
import 'heute.dart';
import 'ausgeflogen.dart';
import 'entdecken.dart';
import 'testen.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _erklaerungZeigen());
  }

  /// Gut sichtbare Erklärung vor dem Nutzungszugriff (Pflicht bei Google).
  Future<void> _erklaerungZeigen() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('erklaerung-gesehen') ?? false) return;
    if (await Nutzung.instanz.hatZugriff()) return;
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const NutzungszugriffErklaerung(),
      ),
    );
    await prefs.setBool('erklaerung-gesehen', true);
  }

  @override
  Widget build(BuildContext context) {
    final seiten = [
      HeuteScreen(zuTab: (i) => setState(() => _tab = i)),
      const TestenScreen(),
      const GruppenScreen(),
      const AusgeflogenScreen(),
      const EntdeckenScreen(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: seiten),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today),
            label: tr('Heute'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.bolt_outlined),
            selectedIcon: const Icon(Icons.bolt),
            label: tr('Testen'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.hive_outlined),
            selectedIcon: const Icon(Icons.hive),
            label: tr('Schwärme'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.flight_takeoff),
            selectedIcon: const Icon(Icons.flight_takeoff),
            label: tr('Ausgeflogen'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: tr('Entdecken'),
          ),
        ],
      ),
    );
  }
}

class NutzungszugriffErklaerung extends StatelessWidget {
  const NutzungszugriffErklaerung({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Nutzungszugriff'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(
            Icons.timer_outlined,
            size: 56,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(tr('Damit Tests automatisch zählen'), style: t.headlineSmall),
          const SizedBox(height: 12),
          Text(
            tr(
              'TwelveUp kann automatisch erkennen, ob du eine Test-App heute lange genug geöffnet hast. Dafür braucht die App den Nutzungszugriff von Android.',
            ),
          ),
          const SizedBox(height: 12),
          for (final z in [
            'TwelveUp liest nur, wie lange die Apps auf deiner Test-Liste heute offen waren.',
            'Andere Apps werden nicht ausgewertet und nicht hochgeladen.',
            'Was du in den Apps machst, sieht TwelveUp nicht.',
            'Du kannst den Zugriff jederzeit in den Android-Einstellungen wieder entziehen.',
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(tr(z))),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            tr(
              'Ohne Nutzungszugriff kannst du TwelveUp trotzdem nutzen, Tests werden dann aber nicht automatisch gezählt.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.outline),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () async {
              await Nutzung.instanz.einstellungenOeffnen();
              if (context.mounted) Navigator.pop(context);
            },
            child: Text(tr('Zustimmen und Einstellungen öffnen')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Später')),
          ),
        ],
      ),
    );
  }
}

/// Kleiner Hinweis, wenn der Nutzungszugriff fehlt.
class NutzungsHinweis extends StatelessWidget {
  const NutzungsHinweis({super.key});

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    if (d.ich.nutzungszugriff) return const SizedBox.shrink();
    return Card(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: ListTile(
        leading: const Icon(Icons.timer_outlined),
        title: Text(tr('Nutzungszugriff fehlt')),
        subtitle: Text(tr('Ohne ihn zählen Tests nicht automatisch.')),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const NutzungszugriffErklaerung(),
          ),
        ),
      ),
    );
  }
}
