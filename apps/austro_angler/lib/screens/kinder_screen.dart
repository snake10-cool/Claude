import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/fische.dart';
import '../models/fang.dart';
import '../services/kinder.dart';
import '../i18n/sprache.dart';
import 'fangbuch_screen.dart';
import 'lexikon_screen.dart';
import 'quiz_screen.dart';
import 'widgets.dart';

/// Fragt die Eltern-PIN ab. Gibt die eingegebene PIN zurück (oder null).
Future<String?> pinAbfragen(BuildContext context,
    {String titel = 'Eltern-PIN', String? hinweis}) {
  final pin = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: T(titel),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hinweis != null) T(hinweis),
          TextField(
            controller: pin,
            autofocus: true,
            obscureText: true,
            maxLength: 4,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: tr('4 Ziffern')),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const T('Abbrechen')),
        FilledButton(
            onPressed: () => Navigator.pop(context, pin.text),
            child: const T('OK')),
      ],
    ),
  );
}

/// Kinder-Modus einschalten (aus den Einstellungen): PIN zweimal eingeben.
Future<void> kinderModusEinschalten(BuildContext context) async {
  final pin = await pinAbfragen(context,
      titel: 'Eltern-PIN festlegen',
      hinweis: 'Mit dieser PIN verlassen Eltern den Kinder-Modus wieder.');
  if (pin == null || !context.mounted) return;
  if (!KinderModus.pinGueltig(pin)) {
    meldung(context, 'Die PIN braucht genau 4 Ziffern.');
    return;
  }
  final nochmal = await pinAbfragen(context, titel: 'PIN wiederholen');
  if (nochmal == null || !context.mounted) return;
  if (nochmal != pin) {
    meldung(context, 'Die PINs stimmen nicht überein.');
    return;
  }
  await kinderModus.einschalten(pin);
  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
}

/// Einfache Startseite für Kinder: große Knöpfe, Sticker, kein Feed.
class KinderStartseite extends StatelessWidget {
  const KinderStartseite({super.key});

  Future<void> _stickerZeigen(BuildContext context, List<String> neu) async {
    if (neu.isEmpty || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const T('Neuer Sticker! 🎉', textAlign: TextAlign.center),
        content: Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [for (final s in neu) _Sticker(s, gross: true)],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const T('Juhu!')),
        ],
      ),
    );
  }

  Future<void> _fang(BuildContext context) async {
    final fang = await Navigator.of(context).push<Fang>(MaterialPageRoute(
        builder: (_) => const FangFormular(nurPrivat: true)));
    if (fang == null) return;
    final neu = await kinderModus.nachFang(fang.fischId);
    if (context.mounted) await _stickerZeigen(context, neu);
  }

  Future<void> _fische(BuildContext context) async {
    final neu = await kinderModus.lexikonBesucht();
    if (!context.mounted) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LexikonScreen()));
    if (context.mounted) await _stickerZeigen(context, neu);
  }

  Future<void> _quiz(BuildContext context) async {
    var neu = <String>[];
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => FischQuizScreen(
            fertig: (p, von) async => neu = await kinderModus.nachQuiz(p, von))));
    if (context.mounted) await _stickerZeigen(context, neu);
  }

  Future<void> _eltern(BuildContext context) async {
    final pin = await pinAbfragen(context);
    if (pin == null || !context.mounted) return;
    if (!kinderModus.pinRichtig(pin)) {
      meldung(context, 'Falsche PIN.');
      return;
    }
    final wahl = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const T('Eltern'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'aus'),
            child: const T('Kinder-Modus beenden'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'pin'),
            child: const T('PIN ändern'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (wahl == 'aus') {
      await kinderModus.ausschalten(pin);
    } else if (wahl == 'pin') {
      final neu = await pinAbfragen(context, titel: 'Neue PIN');
      if (neu == null || !context.mounted) return;
      final ok = await kinderModus.pinAendern(pin, neu);
      if (context.mounted) {
        meldung(context,
            ok ? 'PIN geändert.' : 'Die PIN braucht genau 4 Ziffern.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final farben = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const T('Kinder-Modus'),
        actions: [
          TextButton.icon(
            onPressed: () => _eltern(context),
            icon: const Icon(Icons.lock_outline),
            label: const T('Eltern'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: kinderModus,
        builder: (context, _) {
          final fangSticker = [
            for (final s in kinderModus.sticker)
              if (s.startsWith('fang:')) s,
          ]..sort();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              T('Hallo, junge Anglerin, junger Angler! 🎣',
                  style: text.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              _GrosserKnopf('🐟', 'Fang eintragen', farben.primaryContainer,
                  () => _fang(context)),
              _GrosserKnopf('📖', 'Fische kennenlernen',
                  farben.secondaryContainer, () => _fische(context)),
              _GrosserKnopf('❓', 'Quiz', farben.tertiaryContainer,
                  () => _quiz(context)),
              const SizedBox(height: 16),
              T('Meine Sticker', style: text.titleLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final s in festeSticker)
                    _Sticker(s, verdeckt: !kinderModus.sticker.contains(s)),
                  for (final s in fangSticker) _Sticker(s),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                trx('{} von {} Fischarten gefangen', [
                  fangSticker.length,
                  fische.where((f) => !f.ausgestorben).length,
                ]),
                style: text.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GrosserKnopf extends StatelessWidget {
  const _GrosserKnopf(this.symbol, this.text, this.farbe, this.onTap);

  final String symbol;
  final String text;
  final Color farbe;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: farbe,
          borderRadius: BorderRadius.circular(24),
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: SizedBox(
              height: 110,
              child: Row(
                children: [
                  const SizedBox(width: 24),
                  Text(symbol, style: const TextStyle(fontSize: 52)),
                  const SizedBox(width: 20),
                  Expanded(
                    child: T(text,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Sticker extends StatelessWidget {
  const _Sticker(this.id, {this.verdeckt = false, this.gross = false});

  final String id;
  final bool verdeckt;
  final bool gross;

  @override
  Widget build(BuildContext context) {
    final (symbol, name) = stickerInfo(id);
    final groesse = gross ? 96.0 : 76.0;
    return Opacity(
      opacity: verdeckt ? 0.3 : 1,
      child: SizedBox(
        width: groesse,
        child: Column(
          children: [
            CircleAvatar(
              radius: groesse / 2.6,
              backgroundColor: verdeckt
                  ? Colors.grey.shade300
                  : Colors.amber.shade200,
              child: Text(verdeckt ? '❔' : symbol,
                  style: TextStyle(fontSize: groesse / 2.8)),
            ),
            const SizedBox(height: 4),
            T(name,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
