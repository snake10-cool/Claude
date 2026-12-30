import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../main.dart';
import '../services/alle_gewaesser.dart';
import '../services/fern_konfig.dart';
import '../services/kachel_cache.dart';
import '../i18n/sprache.dart';
import 'widgets.dart';

/// Kachel-Vorlage für den Offline-Download aus der Fern-Konfig
/// (`offlineKacheln`), nur wenn sie erlaubt ist (siehe [vorladenErlaubt]).
String? offlineKachelQuelle() {
  final v = fernKonfig.daten.roh['offlineKacheln'];
  return v is String && vorladenErlaubt(v.trim()) ? v.trim() : null;
}

/// Heimatort und bis zu fünf Lieblingsgewässer – das Gebiet für die
/// Offline-Karte.
List<(String, LatLng)> offlineOrte(BuildContext context) {
  final s = SpeicherScope.of(context);
  final orte = <(String, LatLng)>[];
  if (s.heimatLat != null && s.heimatLon != null) {
    orte.add((s.heimatName.isEmpty ? tr('Heimatort') : s.heimatName,
        LatLng(s.heimatLat!, s.heimatLon!)));
  }
  for (final id in s.favoriten) {
    if (orte.length >= 6) break;
    for (final g in alleGewaesser.liste) {
      if (g.id == id) {
        orte.add((g.name, g.position));
        break;
      }
    }
  }
  return orte;
}

/// Offline-Modus: was ohne Netz geht, Karte fürs Gebiet vorab speichern.
class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  late Future<(int, int)> _groesse = KachelCache.groesse();
  (int, int)? _fortschritt;
  bool _abbrechen = false;

  Future<void> _speichern(String quelle, List<LatLng> orte) async {
    final kacheln = kachelnUm(orte, radiusKm: 5, zVon: 9, zBis: 15);
    setState(() {
      _abbrechen = false;
      _fortschritt = (0, kacheln.length);
    });
    final neu = await KachelCache.vorladen(
      quelle,
      kacheln,
      abbrechen: () => _abbrechen || !mounted,
      fortschritt: (f, g) {
        if (mounted && (f % 10 == 0 || f == g)) {
          setState(() => _fortschritt = (f, g));
        }
      },
    );
    if (!mounted) return;
    setState(() {
      _fortschritt = null;
      _groesse = KachelCache.groesse();
    });
    meldung(context, trx('{} Kartenteile gespeichert.', [neu]));
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('offline')) return const FunktionAusSeite('Offline-Modus');
    final text = Theme.of(context).textTheme;
    final quelle = offlineKachelQuelle();
    final orte = offlineOrte(context);
    final f = _fortschritt;
    return Scaffold(
      appBar: AppBar(title: const T('Offline-Modus')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          StreamBuilder<List<ConnectivityResult>>(
            stream: Connectivity().onConnectivityChanged,
            builder: (context, snap) {
              final offline = snap.data != null &&
                  snap.data!.every((r) => r == ConnectivityResult.none);
              return HinweisKarte(
                offline
                    ? 'Du bist gerade offline. Alles mit ✅ funktioniert '
                        'trotzdem.'
                    : 'Am Wasser oft kein Netz? Diese Teile der App '
                        'funktionieren auch ohne Internet.',
                icon: offline ? Icons.cloud_off : Icons.cloud_done_outlined,
              );
            },
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Titel('✅ Ohne Netz verfügbar'),
                  const _Zeile('Schonzeiten und Brittelmaße aller Bundesländer'),
                  const _Zeile('Gewässerliste, Fischlexikon, Knoten, Quiz'),
                  if (funktionAn('fischerkarte'))
                    const _Zeile('Digitale Fischerkarte mit QR-Code'),
                  if (funktionAn('lizenz_erinnerung'))
                    const _Zeile('Meine Lizenzen und Erinnerungen'),
                  const _Zeile('Fangbuch: neue Fänge werden gespeichert und '
                      'hochgeladen, sobald wieder Netz da ist'),
                  const _Zeile('Zuletzt geladene Feed- und Vereinsdaten '
                      '(Offline-Speicher)'),
                  const SizedBox(height: 8),
                  const Titel('📶 Nur mit Netz'),
                  // Nur nennen, was es in der App gibt.
                  _Zeile(
                      [
                        for (final (i, teil) in tr(
                                'Wetter, Beißindex, Angelplaner')
                            .split(', ')
                            .indexed)
                          if (i == 0 ||
                              funktionAn(i == 1 ? 'beissindex' : 'planer'))
                            teil,
                      ].join(', '),
                      an: false),
                  _Zeile(
                      funktionAn('ki')
                          ? 'Google-Karte, neue Feed-Beiträge, Austro AI'
                          : tr('Google-Karte, neue Feed-Beiträge, Austro AI')
                              .replaceFirst(', Austro AI', ''),
                      an: false),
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
                  const Titel('🗺️ Karte offline'),
                  FutureBuilder<(int, int)>(
                    future: _groesse,
                    builder: (context, s) {
                      final g = s.data;
                      return Text(
                        g == null
                            ? ''
                            : trx('{} Kartenteile gespeichert ({} MB)', [
                                g.$2,
                                (g.$1 / 1024 / 1024).toStringAsFixed(1),
                              ]),
                        style: text.bodySmall,
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  if (orte.isEmpty)
                    const T('Wähle einen Heimatort oder folge Gewässern (⭐), '
                        'dann kannst du die Karte dafür speichern.')
                  else
                    Text(trx('Gebiet: je 5 km um {}', [
                      orte.map((o) => o.$1).join(', '),
                    ])),
                  const SizedBox(height: 8),
                  if (f != null) ...[
                    LinearProgressIndicator(
                        value: f.$2 == 0 ? null : f.$1 / f.$2),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: Text('${f.$1} / ${f.$2}')),
                        TextButton(
                          onPressed: () => _abbrechen = true,
                          child: const T('Abbrechen'),
                        ),
                      ],
                    ),
                  ] else
                    FilledButton.icon(
                      onPressed: quelle == null || orte.isEmpty
                          ? null
                          : () => _speichern(
                              quelle, [for (final o in orte) o.$2]),
                      icon: const Icon(Icons.download_for_offline_outlined),
                      label: const T('Für offline speichern'),
                    ),
                  if (quelle == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: T(
                          'Das Vorab-Speichern ganzer Gebiete ist bald '
                          'verfügbar. Bis dahin merkt sich die App jeden '
                          'Kartenausschnitt, den du dir ansiehst.',
                          style: text.bodySmall),
                    ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => OfflineKarteScreen(
                                    orte: orte, quelle: quelle))),
                        icon: const Icon(Icons.map_outlined),
                        label: const T('Offline-Karte ansehen'),
                      ),
                      TextButton(
                        onPressed: f != null
                            ? null
                            : () async {
                                await KachelCache.leeren();
                                if (mounted) {
                                  setState(() =>
                                      _groesse = KachelCache.groesse());
                                }
                              },
                        child: const T('Speicher leeren'),
                      ),
                    ],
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

class _Zeile extends StatelessWidget {
  const _Zeile(this.text, {this.an = true});

  final String text;
  final bool an;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(an ? Icons.check_circle : Icons.wifi,
                size: 18, color: an ? Colors.green : Colors.grey),
            const SizedBox(width: 8),
            Expanded(child: T(text)),
          ],
        ),
      );
}

/// Einfache Karte aus gespeicherten Kacheln (geht ohne Netz).
class OfflineKarteScreen extends StatelessWidget {
  const OfflineKarteScreen({super.key, required this.orte, this.quelle});

  final List<(String, LatLng)> orte;
  final String? quelle;

  @override
  Widget build(BuildContext context) {
    final start = orte.isEmpty ? const LatLng(48.258, 13.040) : orte.first.$2;
    return Scaffold(
      appBar: AppBar(title: const T('Offline-Karte')),
      body: FlutterMap(
        options: MapOptions(initialCenter: start, initialZoom: 13),
        children: [
          TileLayer(
            urlTemplate:
                quelle ?? 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.snake10.austroangler',
            tileProvider: kachelProvider,
          ),
          MarkerLayer(
            markers: [
              for (final o in orte)
                Marker(
                  point: o.$2,
                  width: 40,
                  height: 40,
                  alignment: Alignment.topCenter,
                  child: Tooltip(
                    message: o.$1,
                    child: Icon(Icons.location_on,
                        size: 40, color: Colors.red.shade700),
                  ),
                ),
            ],
          ),
          const RichAttributionWidget(
            attributions: [
              TextSourceAttribution('© OpenStreetMap-Mitwirkende'),
            ],
          ),
        ],
      ),
    );
  }
}
