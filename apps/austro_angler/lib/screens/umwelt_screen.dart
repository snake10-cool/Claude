import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/gewaesser.dart';
import '../main.dart';
import '../models/bundesland.dart';
import '../services/fern_konfig.dart';
import '../services/umwelt.dart';
import '../i18n/sprache.dart';
import 'konto_screen.dart';
import 'ort_waehlen.dart';
import 'widgets.dart';

/// Umwelt-Meldung: Fischsterben, Verschmutzung, invasive Art …
class UmweltScreen extends StatefulWidget {
  const UmweltScreen({super.key, this.gewaesser = '', this.ort, this.land});

  final String gewaesser;
  final LatLng? ort;
  final Bundesland? land;

  @override
  State<UmweltScreen> createState() => _UmweltScreenState();
}

class _UmweltScreenState extends State<UmweltScreen> {
  var _art = UmweltArt.fischsterben;
  final _text = TextEditingController();
  late final _gewaesser = TextEditingController(text: widget.gewaesser);
  late LatLng? _ort = widget.ort;
  Bundesland? _land;
  Uint8List? _foto;
  bool _sendet = false;
  bool _gespeichert = false;

  @override
  void dispose() {
    _text.dispose();
    _gewaesser.dispose();
    super.dispose();
  }

  Future<void> _fotoWaehlen() async {
    final datei = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 50);
    if (datei == null) return;
    final bytes = await datei.readAsBytes();
    if (mounted) setState(() => _foto = bytes);
  }

  Future<void> _speichern(Bundesland land) async {
    final konto = KontoScope.of(context);
    if (konto?.uid == null) {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const KontoScreen()));
      return;
    }
    if (_text.text.trim().isEmpty) {
      meldung(context, 'Bitte kurz beschreiben, was du beobachtet hast.');
      return;
    }
    setState(() => _sendet = true);
    try {
      final foto = _foto == null ? null : base64Encode(_foto!);
      await umweltMelden(
        uid: konto!.uid!,
        nutzerName: konto.name ?? '',
        art: _art,
        text: _text.text,
        land: land,
        gewaesser: _gewaesser.text.trim(),
        ort: _ort,
        fotoBase64: foto != null && foto.length < 400000 ? foto : null,
      );
      if (!mounted) return;
      setState(() => _gespeichert = true);
      meldung(context, 'Danke! Deine Meldung ist beim Team.');
    } catch (e) {
      if (mounted) meldung(context, trx('Senden fehlgeschlagen: {}', ['$e']));
    } finally {
      if (mounted) setState(() => _sendet = false);
    }
  }

  Future<void> _mailen(Bundesland land, UmweltKontakt? kontakt) async {
    final (betreff, text) = umweltMail(
      art: _art,
      text: _text.text,
      land: land,
      gewaesser: _gewaesser.text.trim(),
      ort: _ort,
    );
    final ok = await launchUrl(mailtoLink(kontakt?.email, betreff, text));
    if (!ok && mounted) meldung(context, 'Kein E-Mail-Programm gefunden.');
  }

  @override
  Widget build(BuildContext context) {
    if (!funktionAn('umwelt')) return const FunktionAusSeite('Umwelt-Meldungen');
    final speicher = SpeicherScope.of(context);
    final land = _land ?? widget.land ?? speicher.bundesland;
    final kontakt = umweltKontakt(land);
    final verband = landesverbaende[land];
    final text = Theme.of(context).textTheme;
    final admin = KontoScope.of(context)?.istAdmin ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const T('Umwelt-Meldung'),
        actions: [
          if (admin)
            IconButton(
              tooltip: tr('Eingegangene Meldungen'),
              icon: const Icon(Icons.inbox_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const UmweltAdminScreen())),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          HinweisKarte(
            trx('Akute Gefahr (Ölfilm, Fischsterben im Gang)? Sofort '
                'anrufen: {}', [notruf(land)]),
            icon: Icons.emergency_outlined,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final a in UmweltArt.values)
                ChoiceChip(
                  label: Text('${a.symbol} ${tr(a.titel)}'),
                  selected: _art == a,
                  onSelected: (_) => setState(() => _art = a),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            maxLines: 5,
            maxLength: 2000,
            decoration: InputDecoration(
              labelText: tr('Was hast du beobachtet?'),
              hintText: tr('z. B. viele tote Fische am Ufer, Geruch, Farbe '
                  'des Wassers, seit wann …'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _gewaesser,
            maxLength: 200,
            decoration: InputDecoration(labelText: tr('Gewässer (optional)')),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<Bundesland>(
            initialValue: land,
            decoration: InputDecoration(labelText: tr('Bundesland')),
            items: [
              for (final b in sichtbareLaender(land))
                DropdownMenuItem(value: b, child: Text(tr(b.name))),
            ],
            onChanged: (b) => setState(() => _land = b),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await Navigator.of(context).push<LatLng>(
                      MaterialPageRoute(
                          builder: (_) => OrtWaehlen(start: _ort)));
                  if (p != null) setState(() => _ort = p);
                },
                icon: const Icon(Icons.place_outlined),
                label: Text(_ort == null
                    ? tr('Ort auf Karte wählen')
                    : '${_ort!.latitude.toStringAsFixed(4)}, '
                        '${_ort!.longitude.toStringAsFixed(4)}'),
              ),
              OutlinedButton.icon(
                onPressed: _fotoWaehlen,
                icon: const Icon(Icons.photo_library_outlined),
                label: T(_foto == null ? 'Foto (optional)' : 'Foto ändern'),
              ),
              if (_foto != null)
                IconButton(
                  tooltip: tr('Foto entfernen'),
                  onPressed: () => setState(() => _foto = null),
                  icon: const Icon(Icons.hide_image_outlined),
                ),
            ],
          ),
          if (_foto != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(_foto!, height: 160, fit: BoxFit.cover),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _sendet || _gespeichert ? null : () => _speichern(land),
            icon: Icon(_gespeichert ? Icons.check : Icons.send),
            label: T(_gespeichert ? 'An das Team gemeldet' : 'An das Team melden'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _mailen(land, kontakt),
            icon: const Icon(Icons.mail_outline),
            label: Text(kontakt?.email == null
                ? tr('An Behörde schicken (E-Mail)')
                : trx('An {} schicken', [
                    kontakt!.name.isEmpty ? kontakt.email! : kontakt.name
                  ])),
          ),
          const SizedBox(height: 6),
          T(
            kontakt?.email != null
                ? 'Die E-Mail ist vorbefüllt – du kannst sie vor dem Senden '
                    'noch ändern und das Foto anhängen.'
                : trx('Die E-Mail ist vorbefüllt – den Empfänger trägst du '
                    'selbst ein. Zuständig ist {}.', [zustaendigAllgemein(land)]),
            style: text.bodySmall,
          ),
          if (kontakt?.telefon != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.phone),
              title: Text(kontakt!.telefon!),
              subtitle: kontakt.name.isEmpty ? null : Text(kontakt.name),
              onTap: () => launchUrl(Uri(
                  scheme: 'tel',
                  path: kontakt.telefon!.replaceAll(RegExp(r'[^0-9+]'), ''))),
            ),
          if (verband != null)
            TextButton.icon(
              onPressed: () => launchUrl(Uri.parse(verband.$2),
                  mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new),
              label: Text(tr(verband.$1)),
            ),
        ],
      ),
    );
  }
}

/// Nur Admin: eingegangene Umwelt-Meldungen.
class UmweltAdminScreen extends StatelessWidget {
  const UmweltAdminScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const T('Umwelt-Meldungen')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('umwelt_meldungen')
              .orderBy('erstellt', descending: true)
              .limit(100)
              .snapshots(),
          builder: (context, snap) {
            final docs = snap.data?.docs ?? const [];
            if (docs.isEmpty) {
              return Center(
                  child: T(snap.hasData ? 'Keine Meldungen.' : 'Lädt …'));
            }
            return ListView(
              children: [
                for (final d in docs)
                  ListTile(
                    leading: Text(
                        UmweltArt.values
                                .asNameMap()[d.data()['art']]
                                ?.symbol ??
                            '⚠️',
                        style: const TextStyle(fontSize: 24)),
                    title: Text(d.data()['text'] as String? ?? ''),
                    subtitle: Text([
                      at(d.data()['nutzerName'] as String? ?? ''),
                      d.data()['bundesland'] as String? ?? '',
                      d.data()['gewaesser'] as String? ?? '',
                      if (d.data()['lat'] is num)
                        '${(d.data()['lat'] as num).toStringAsFixed(4)}, '
                            '${(d.data()['lon'] as num).toStringAsFixed(4)}',
                      if (d.data()['foto'] != null) '📷',
                    ].where((t) => t.isNotEmpty).join(' · ')),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => d.reference.delete(),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
