import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/fische.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../models/fang.dart';
import '../models/gewaesser.dart';
import '../services/alle_gewaesser.dart';
import '../services/fang_dienst.dart';
import '../services/fern_konfig.dart';
import '../services/ki.dart';
import 'fangbuch_screen.dart';
import 'petri_screen.dart';
import 'premium_screen.dart';
import 'widgets.dart';

/// Schonzeiten und Maße, die nur an diesem Gewässer gelten (ab 1.7).
class RevierRegelnKarte extends StatelessWidget {
  const RevierRegelnKarte(this.g, {super.key});

  final Gewaesser g;

  @override
  Widget build(BuildContext context) {
    final regeln = FernDaten.regelnJeFisch(alleGewaesser.regelnRoh(g));
    if (regeln.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Titel('📏 Regeln an diesem Gewässer'),
            for (final e in regeln.entries)
              if (fischById(e.key) case final f?)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: T(f.name),
                  subtitle: Text(tr('Schonzeit: {} · Mindestmaß: {}')
                      .replaceFirst('{}', tr(e.value.schonzeitText))
                      .replaceFirst('{}', tr(e.value.mindestmassText))),
                ),
            const T('Im Zweifel gilt, was auf deiner Karte steht.'),
          ],
        ),
      ),
    );
  }
}

/// Fisch fotografieren: Art und ob er hier gerade geschont ist (ab 1.7).
class FotoErkennenKnopf extends StatefulWidget {
  const FotoErkennenKnopf(this.g, {super.key});

  final Gewaesser g;

  @override
  State<FotoErkennenKnopf> createState() => _FotoErkennenKnopfState();
}

class _FotoErkennenKnopfState extends State<FotoErkennenKnopf> {
  bool _laeuft = false;

  Future<void> _erkennen() async {
    final datei = await ImagePicker().pickImage(
        source: ImageSource.camera, maxWidth: 1280, imageQuality: 85);
    if (datei == null) return;
    final bild = await datei.readAsBytes();
    if (!mounted || !await kiEinwilligung(context) || !mounted) return;
    if (!await kiFotoGratis(context) || !mounted) return;
    final konto = KontoScope.of(context);
    setState(() => _laeuft = true);
    try {
      final e = await petriKi.fotoBestimmen(bild, konto: konto);
      if (!mounted) return;
      final f = e.fischId == null ? null : fischById(e.fischId!);
      final regel = f == null
          ? null
          : FernDaten.regelnJeFisch(alleGewaesser.regelnRoh(widget.g))[f.id] ??
              f.regel(widget.g.land);
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [
              if (regel != null)
                HinweisKarte(
                  switch (regel.istGeschont(DateTime.now())) {
                    true => 'Heute geschont – schonend zurücksetzen.',
                    false => 'Heute keine Schonzeit. Mindestmaß prüfen: '
                        '${regel.mindestmassText}.',
                    null => 'Schonzeit unbekannt – bitte prüfen.',
                  },
                  icon: Icons.event_available_outlined,
                ),
              FotoErgebnisKarte(e),
            ],
          ),
        ),
      );
    } on KiFehler catch (e) {
      if (mounted) meldung(context, e.text);
    } finally {
      if (mounted) setState(() => _laeuft = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        onPressed: _laeuft ? null : _erkennen,
        icon: const Icon(Icons.photo_camera_outlined),
        label: T(_laeuft ? 'Wird erkannt …' : 'Fisch per Foto erkennen'),
      );
}

/// Öffentliche Fänge anderer an diesem Gewässer (ab 1.7).
class FaengeHierKarte extends StatefulWidget {
  const FaengeHierKarte(this.g, {super.key});

  final Gewaesser g;

  @override
  State<FaengeHierKarte> createState() => _FaengeHierKarteState();
}

class _FaengeHierKarteState extends State<FaengeHierKarte> {
  late final _faenge = fangDienst.faengeAmGewaesser(widget.g.anzeigeName);

  @override
  Widget build(BuildContext context) {
    final konto = KontoScope.of(context);
    return StreamBuilder<List<Fang>>(
      stream: _faenge,
      builder: (context, snap) {
        final faenge = [
          for (final f in snap.data ?? const <Fang>[])
            if (!(konto?.istBlockiert(f.uid) ?? false)) f,
        ];
        if (faenge.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Titel('📸 Fänge an diesem Gewässer'),
            for (final f in faenge.take(5)) FangKarte(f),
          ],
        );
      },
    );
  }
}
