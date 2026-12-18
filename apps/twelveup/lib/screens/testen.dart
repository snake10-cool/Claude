import 'package:flutter/material.dart';

import '../i18n/sprache.dart';
import '../widgets/gemeinsam.dart';
import 'listen.dart';

/// Schnelltest-Liste und 16-Tage-Liste in einem Tab.
class TestenScreen extends StatelessWidget {
  const TestenScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: Text(tr('Testen')),
        actions: leistenAktionen(context),
        bottom: TabBar(
          tabs: [
            Tab(icon: const Icon(Icons.bolt), text: tr('Schnelltest')),
            Tab(icon: const Icon(Icons.event_repeat), text: tr('16 Tage')),
          ],
        ),
      ),
      body: const TabBarView(
        children: [
          ListenScreen(schnell: true, eingebettet: true),
          ListenScreen(schnell: false, eingebettet: true),
        ],
      ),
    ),
  );
}
