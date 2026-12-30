import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/fern_konfig.dart';
import '../main.dart';
import '../data/bilder.dart';
import '../models/bundesland.dart';
import '../models/gewaesser.dart';
import '../services/abo.dart';
import '../services/alle_gewaesser.dart';
import '../services/fang_dienst.dart';
import 'konto_screen.dart';
import '../i18n/sprache.dart';

/// Webseite mit Datenschutz, Nutzungsbedingungen, Impressum usw.
const webseite = 'https://austro-angler-202495bd.web.app';

/// Öffnet eine Unterseite der Webseite, z. B. `datenschutz`.
/// Platzhalter, wenn eine Funktion aus der Ferne abgeschaltet ist.
class FunktionAus extends StatelessWidget {
  const FunktionAus(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🛠️', style: TextStyle(fontSize: 44)),
              const SizedBox(height: 8),
              Text(trx('{} ist gerade vorübergehend nicht verfügbar.', [tr(name)]),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              const T('Wir arbeiten daran – bald geht es wieder.',
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

/// Ganze Seite mit [FunktionAus] (für eigene Bildschirme).
class FunktionAusSeite extends StatelessWidget {
  const FunktionAusSeite(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: T(name)),
        body: FunktionAus(name),
      );
}

/// Link zu einem öffentlichen Fang – öffnet sich auch ohne App im Browser.
String fangLink(String fangId) => '$webseite/fang?id=$fangId';

Future<void> fangLinkTeilen(String fangId, String fischName) =>
    SharePlus.instance.share(ShareParams(
      text: trx('Petri Heil! Mein {} 🎣 {}', [fischName, fangLink(fangId)]),
    ));

/// Teilt das Bild unter [schluessel] (ein [RepaintBoundary]) als PNG mit
/// [text] und dem Download-Link der App.
Future<void> bildTeilen(GlobalKey schluessel, String dateiname, String text) async {
  final grenze =
      schluessel.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bild = await grenze.toImage(pixelRatio: 3);
  final daten = await bild.toByteData(format: ui.ImageByteFormat.png);
  final ordner = await getTemporaryDirectory();
  final datei = File('${ordner.path}/$dateiname.png');
  await datei.writeAsBytes(daten!.buffer.asUint8List());
  await SharePlus.instance.share(ShareParams(
    files: [XFile(datei.path, mimeType: 'image/png')],
    text: '$text\n$storeLink',
  ));
}

Future<void> webseiteOeffnen(String seite) => launchUrl(
    Uri.parse('$webseite/$seite'),
    mode: LaunchMode.externalApplication);

/// Auswahl des Bundeslands, die dauerhaft gespeichert wird.
class BundeslandWahl extends StatelessWidget {
  const BundeslandWahl({super.key});

  @override
  Widget build(BuildContext context) {
    final speicher = SpeicherScope.of(context);
    return DropdownMenu<Bundesland>(
      key: ValueKey(speicher.bundesland),
      initialSelection: speicher.bundesland,
      label: const T('Bundesland'),
      menuHeight: 460,
      leadingIcon: const Icon(Icons.place_outlined),
      expandedInsets: EdgeInsets.zero,
      dropdownMenuEntries: [
        for (final b in sichtbareLaender(speicher.bundesland))
          DropdownMenuEntry(value: b, label: '${b.flagge} ${tr(b.name)}'),
      ],
      onSelected: (b) {
        if (b != null) speicher.bundeslandSetzen(b);
      },
    );
  }
}

/// Google-Play-Seite der App (für geteilte Bilder).
const storeLink =
    'https://play.google.com/store/apps/details?id=com.snake10.austroangler';

/// Kurzform des Download-Links für Bilder.
const storeLinkKurz = 'Google Play: „Austro Angler“';

/// Hinweis zu Daten aus Südtirol und Trentino (nicht amtlich geprüft).
const italienHinweis = 'Angaben ohne Gewähr – bitte vor Ort prüfen';

/// Zeigt [italienHinweis], wenn [land] Südtirol oder Trentino ist.
class OhneGewaehrHinweis extends StatelessWidget {
  const OhneGewaehrHinweis(this.land, {super.key});

  final Bundesland land;

  @override
  Widget build(BuildContext context) => land.staat == 'IT'
      ? const HinweisKarte(italienHinweis, icon: Icons.warning_amber)
      : const SizedBox.shrink();
}

/// Fußzeile für geteilte Bilder: App-Logo, Name und Download-Link.
class MarkenFuss extends StatelessWidget {
  const MarkenFuss({super.key, this.farbe = Colors.white});

  final Color farbe;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset('assets/icon/app.png', width: 34, height: 34),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Austro Angler',
                    style: TextStyle(
                        fontFamily: 'Barlow',
                        color: farbe,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
                Text(trx('Gratis laden – {}', [storeLinkKurz]),
                    style: TextStyle(
                        fontFamily: 'Barlow',
                        color: farbe.withValues(alpha: 0.8),
                        fontSize: 11)),
              ],
            ),
          ),
        ],
      );
}

class HinweisKarte extends StatelessWidget {
  const HinweisKarte(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final farben = Theme.of(context).colorScheme;
    return Card(
      color: farben.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: farben.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: T(
                text,
                style: TextStyle(color: farben.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Hinweis mit Knopf zum Anmelden.
class AnmeldenKarte extends StatelessWidget {
  const AnmeldenKarte(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.account_circle_outlined, size: 48),
            const SizedBox(height: 8),
            T(text, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const KontoScreen()),
              ),
              child: const T('Anmelden oder registrieren'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lädt das Foto eines Fangs aus Firestore.
///
/// Stateful, damit das Laden nicht bei jedem Neuaufbau (z. B. jedes
/// „Petri Heil“ im Feed) neu startet und das Bild kurz flackert.
class FangFoto extends StatefulWidget {
  const FangFoto(this.fangId, {super.key, this.hoehe = 220});

  final String fangId;
  final double hoehe;

  @override
  State<FangFoto> createState() => _FangFotoState();
}

class _FangFotoState extends State<FangFoto> {
  late Future<Uint8List?> _foto = fangDienst.foto(widget.fangId);

  @override
  void didUpdateWidget(FangFoto alt) {
    super.didUpdateWidget(alt);
    if (alt.fangId != widget.fangId) _foto = fangDienst.foto(widget.fangId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _foto,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return SizedBox(
            height: widget.hoehe,
            child: const Center(child: CircularProgressIndicator()),
          );
        }
        final bytes = snap.data;
        if (bytes == null) return const SizedBox.shrink();
        return Image.memory(
          bytes,
          height: widget.hoehe,
          width: double.infinity,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        );
      },
    );
  }
}

/// Rückfrage vor dem endgültigen Löschen. Gibt true zurück, wenn bestätigt.
Future<bool> loeschenBestaetigen(BuildContext context, String was) async {
  final ja = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(trx('{} löschen?', [tr(was)])),
      content: const T('Das kann nicht rückgängig gemacht werden.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const T('Abbrechen'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const T('Löschen'),
        ),
      ],
    ),
  );
  return ja == true;
}

/// Nutzername mit @ davor.
String at(String name) => name.isEmpty ? '' : '@$name';

String datumText(DateTime d) => '${d.day}.${d.month}.${d.year}';

String uhrText(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

void meldung(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr(text))));

/// Bild aus den App-Daten mit Quellenangabe darunter.
class QuellenBild extends StatelessWidget {
  const QuellenBild(this.quelle, {super.key, this.hoehe = 200});

  final BildQuelle quelle;
  final double hoehe;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: Colors.white,
            height: hoehe,
            child: Image.asset(
              quelle.pfad,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.image_not_supported)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        T(quelle.text,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

/// Kennzeichnet Premium-Funktionen. Bis das Abo im Play Store kommt, sind sie
/// für alle freigeschaltet.
class PremiumMarke extends StatelessWidget {
  const PremiumMarke({super.key});

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('premium')) return const SizedBox.shrink();
    return Tooltip(
      message: tr(premiumPflicht
          ? 'Premium-Funktion'
          : 'Premium-Funktion – zurzeit für alle gratis'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.amber.shade600,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const T('⭐ Premium',
            style: TextStyle(fontSize: 11, color: Colors.black,
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// Überschrift mit optionaler Premium-Marke.
class Titel extends StatelessWidget {
  const Titel(this.text, {super.key, this.premium = false});

  final String text;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
            child: T(text, style: Theme.of(context).textTheme.titleMedium)),
        if (premium) ...[const SizedBox(width: 8), const PremiumMarke()],
      ],
    );
  }
}


/// Eingabefeld mit Vorschlägen aus allen Gewässern Österreichs.
/// Freier Text ist auch erlaubt (z. B. privater Teich).
class GewaesserFeld extends StatelessWidget {
  const GewaesserFeld({
    super.key,
    required this.anfang,
    required this.geaendert,
    this.label = 'Gewässer',
  });

  final String anfang;
  final void Function(String name, Gewaesser? gewaesser) geaendert;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Autocomplete<Gewaesser>(
      initialValue: TextEditingValue(text: anfang),
      displayStringForOption: (g) => g.anzeigeName,
      optionsBuilder: (v) => alleGewaesser.suchen(v.text,
          land: SpeicherScope.of(context).bundesland,
          bezirk: SpeicherScope.of(context).bezirk),
      optionsViewBuilder: (context, auswaehlen, optionen) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 4,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280, maxWidth: 420),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final g in optionen)
                  ListTile(
                    dense: true,
                    title: Text(tr('${g.marke}${g.name}')),
                    subtitle: Text(
                      '${g.typ.name} · ${g.ort}'
                      '${g.bezirk.isEmpty ? '' : ' · ${g.bezirk}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => auswaehlen(g),
                  ),
              ],
            ),
          ),
        ),
      ),
      onSelected: (g) => geaendert(g.anzeigeName, g),
      fieldViewBuilder: (context, controller, focus, _) => TextField(
        controller: controller,
        focusNode: focus,
        decoration: InputDecoration(
          labelText: tr(label),
          hintText: tr('Name eintippen, z. B. Mattig'),
        ),
        onChanged: (v) => geaendert(v.trim(), alleGewaesser.zuName(v)),
      ),
    );
  }
}

/// Zeigt [child] nur, wenn der Fern-Schalter [id] an ist (Admin-Panel).
class Fern extends StatelessWidget {
  const Fern(this.id, {super.key, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: fernKonfig,
        builder: (context, _) =>
            funktionAn(id) ? child : const SizedBox.shrink(),
      );
}
