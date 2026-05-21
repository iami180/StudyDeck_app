import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models/flashcard.dart';
import '../study/cram_screen.dart';
import '../study/study_screen.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  TodayScreenState createState() => TodayScreenState();
}

class TodayScreenState extends State<TodayScreen> {
  List<Flashcard> _due = [];
  int _totalCards = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    setState(() => _loading = true);
    final state = context.read<AppState>();
    final due = await state.cards.dueNow();
    final decks = await state.decks.allSortedByCreated();
    final examByDeck = {
      for (final d in decks)
        if (d.id != null && d.examDate != null) d.id!: d.examDate!,
    };
    due.sort((a, b) {
      final ea = examByDeck[a.deckId];
      final eb = examByDeck[b.deckId];
      if (ea != null && eb != null) return ea.compareTo(eb);
      if (ea != null) return -1;
      if (eb != null) return 1;
      return a.nextReviewAt.compareTo(b.nextReviewAt);
    });
    final total = await state.cards.count();
    if (mounted) {
      setState(() {
        _due = due;
        _totalCards = total;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    final prefs = context.read<AppState>().prefs;
    final streak = prefs.studyStreak;
    final studiedWeek = prefs.cardsStudiedThisWeek();

    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: reload,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_due.length} cards due',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$_totalCards total · $streak day streak',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Studied $studiedWeek cards this week',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_due.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          _totalCards == 0
                              ? 'Scan your notes to create your first deck.'
                              : 'All caught up! Come back later or add more cards.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    FilledButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => StudyScreen(
                              cardIds: _due.map((c) => c.id!).toList(),
                            ),
                          ),
                        );
                        if (mounted) await reload();
                      },
                      icon: const Icon(Icons.play_arrow),
                      label: Text('Study due (SRS) · ${_due.length}'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => CramScreen(
                              cardIds: _due.map((c) => c.id!).toList(),
                            ),
                          ),
                        );
                        if (mounted) await reload();
                      },
                      icon: const Icon(Icons.bolt_outlined),
                      label: Text('Cram all due · ${_due.length}'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
