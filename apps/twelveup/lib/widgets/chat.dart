import 'package:flutter/material.dart';

import '../dienste/daten.dart';
import '../i18n/sprache.dart';
import '../main.dart';
import '../modelle/modelle.dart';
import 'gemeinsam.dart';

/// Chat für Gruppen, Apps und Direktnachrichten. Mit Wortfilter,
/// Melden (ab 3 Meldungen ausgeblendet) und Blockieren.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.titel, required this.nachrichten});

  final String titel;
  final List<Nachricht> nachrichten;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final liste = widget.nachrichten
        .where(d.nachrichtSichtbar)
        .toList()
        .reversed
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.titel)),
      body: Column(
        children: [
          Expanded(
            child: liste.isEmpty
                ? Leer(
                    tr('Noch keine Nachrichten. Sag Hallo!'),
                    icon: Icons.chat_bubble_outline,
                  )
                : ListView.builder(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    itemCount: liste.length,
                    itemBuilder: (context, i) => _Blase(liste[i]),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 500,
                      decoration: InputDecoration(
                        hintText: tr('Nachricht'),
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: tr('Senden'),
                    onPressed: () {
                      d.chatSenden(widget.nachrichten, _text.text);
                      _text.clear();
                    },
                    icon: const Icon(Icons.send),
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

class _Blase extends StatelessWidget {
  const _Blase(this.n);

  final Nachricht n;

  @override
  Widget build(BuildContext context) {
    final d = DatenScope.of(context);
    final ich = n.vonId == Daten.ichId;
    final s = Theme.of(context).colorScheme;
    return Align(
      alignment: ich ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: ich ? null : () => _menue(context, d),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: const BoxConstraints(maxWidth: 300),
          decoration: BoxDecoration(
            color: ich ? s.primaryContainer : s.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!ich)
                Text(
                  profilName(d, n.vonId),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: s.primary,
                    fontSize: 13,
                  ),
                ),
              Text(n.text),
            ],
          ),
        ),
      ),
    );
  }

  void _menue(BuildContext context, Daten d) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(tr('Nachricht melden')),
              onTap: () {
                d.nachrichtMelden(n);
                Navigator.pop(context);
                hinweis(context, tr('Gemeldet. Danke!'));
              },
            ),
            ListTile(
              leading: const Icon(Icons.block),
              title: Text(
                tr('{name} blockieren', {'name': profilName(d, n.vonId)}),
              ),
              onTap: () {
                d.blockieren(n.vonId);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}
