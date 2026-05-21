import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models/deck.dart';
import '../study/study_screen.dart';
import 'deck_detail_screen.dart';

class DecksListScreen extends StatefulWidget {
  const DecksListScreen({super.key});

  @override
  DecksListScreenState createState() => DecksListScreenState();
}

class DecksListScreenState extends State<DecksListScreen> {
  List<Deck> _decks = [];
  Map<int, int> _cardCounts = {};
  Map<int, double> _mastery = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final state = context.read<AppState>();
    final decks = await state.decks.allSortedByCreated();
    final counts = <int, int>{};
    final mastery = <int, double>{};
    for (final d in decks) {
      if (d.id == null) continue;
      counts[d.id!] = await state.cards.countForDeck(d.id!);
      mastery[d.id!] = await state.cards.masteryForDeck(d.id!);
    }
    if (mounted) {
      setState(() {
        _decks = decks;
        _cardCounts = counts;
        _mastery = mastery;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Decks'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: () {
            setState(() => _loading = true);
            reload();
          }),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _decks.isEmpty
              ? Center(
                  child: Text(
                    'No decks yet.\nTap Scan notes to create one.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: reload,
                  child: ListView.separated(
                    itemCount: _decks.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final d = _decks[i];
                      final count = _cardCounts[d.id] ?? 0;
                      final m = ((_mastery[d.id] ?? 0) * 100).round();
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.layers)),
                        title: Text(d.name),
                        subtitle: Text('$count cards · $m% mastered'),
                        trailing: count > 0
                            ? IconButton(
                                icon: const Icon(Icons.play_circle_outline),
                                onPressed: () async {
                                  final state = context.read<AppState>();
                                  final cards = await state.cards.forDeck(d.id!);
                                  final due = cards.where((c) => c.isDue).toList();
                                  final ids = (due.isNotEmpty ? due : cards)
                                      .map((c) => c.id!)
                                      .toList();
                                  if (ids.isEmpty || !context.mounted) return;
                                  await Navigator.of(context).push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) => StudyScreen(cardIds: ids, deckName: d.name),
                                    ),
                                  );
                                  reload();
                                },
                              )
                            : null,
                        onTap: () async {
                          await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => DeckDetailScreen(deckId: d.id!),
                            ),
                          );
                          reload();
                        },
                      );
                    },
                  ),
                ),
    );
  }
}
