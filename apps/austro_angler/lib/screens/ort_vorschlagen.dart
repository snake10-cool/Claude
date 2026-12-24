import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../i18n/sprache.dart';
import '../main.dart';
import '../models/gewaesser.dart';
import '../services/fang_dienst.dart';
import 'konto_screen.dart';
import 'widgets.dart';

/// Genaue Stelle eines Gewässers auf der Google-Karte antippen und zur
/// Prüfung schicken.
class OrtVorschlagen extends StatefulWidget {
  const OrtVorschlagen(this.g, {super.key});

  final Gewaesser g;

  @override
  State<OrtVorschlagen> createState() => _OrtVorschlagenState();
}

class _OrtVorschlagenState extends State<OrtVorschlagen> {
  LatLng? _punkt;

  String get _koordinaten => '${_punkt!.latitude.toStringAsFixed(6)}, '
      '${_punkt!.longitude.toStringAsFixed(6)}';

  Future<void> _senden() async {
    final konto = KontoScope.of(context);
    if (konto == null) {
      meldung(context, 'Melden geht erst, wenn die Online-Funktionen aktiv sind.');
      return;
    }
    if (!konto.angemeldet) {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const KontoScreen()));
      return;
    }
    try {
      await fangDienst.melden(
          uid: konto.uid!,
          typ: 'ortsvorschlag',
          bezug: widget.g.id,
          text: 'Ortsvorschlag für ${widget.g.name}: $_koordinaten');
      if (!mounted) return;
      meldung(context, 'Danke! Dein Vorschlag wird geprüft.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) meldung(context, 'Senden hat nicht geklappt.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final start = widget.g.position;
    return Scaffold(
      appBar: AppBar(title: const T('Ortsvorschlag')),
      body: GoogleMap(
        mapType: MapType.hybrid,
        initialCameraPosition: CameraPosition(
            target: LatLng(start.latitude, start.longitude), zoom: 13),
        onTap: (p) => setState(() => _punkt = p),
        markers: {
          if (_punkt != null)
            Marker(markerId: const MarkerId('wahl'), position: _punkt!),
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _punkt == null ? null : _senden,
            child: Text(_punkt == null
                ? tr('Stelle auf der Karte antippen')
                : '${tr('Senden')}: $_koordinaten'),
          ),
        ),
      ),
    );
  }
}
