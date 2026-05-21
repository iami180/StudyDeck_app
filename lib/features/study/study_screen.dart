import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/sm2_scheduler.dart';
import '../../data/models/flashcard.dart';

class StudyScreen extends StatefulWidget {
  const StudyScreen({
    super.key,
    required this.cardIds,
    this.deckName,
  });

  final List<int> cardIds;
  final String? deckName;

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  List<Flashcard> _queue = [];
  int _index = 0;
  bool _showAnswer = false;
  bool _loading = true;
  int _reviewed = 0;
  bool _sessionRecorded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final cards = <Flashcard>[];
    for (final id in widget.cardIds) {
      final c = await state.cards.getById(id);
      if (c != null) cards.add(c);
    }
    if (mounted) {
      setState(() {
        _queue = cards;
        _loading = false;
      });
    }
  }

  Flashcard? get _current =>
      _index < _queue.length ? _queue[_index] : null;

  Future<void> _finishSession() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Session complete · $_reviewed cards reviewed')),
    );
    Navigator.pop(context, true);
  }

  Future<void> _rate(StudyRating rating) async {
    final card = _current;
    if (card == null) return;

    final state = context.read<AppState>();
    Sm2Scheduler.applyRating(card, rating);
    await state.cards.save(card);

    if (!_sessionRecorded) {
      await state.prefs.recordStudySession();
      _sessionRecorded = true;
    }
    await state.prefs.addCardsStudied(1);
    await state.refresh();

    setState(() {
      _reviewed++;
      _showAnswer = false;
      if (rating == StudyRating.again) {
        final requeue = _queue.removeAt(_index);
        final insertAt = (_index + 1).clamp(0, _queue.length);
        _queue.insert(insertAt, requeue);
      } else {
        _index++;
      }
    });

    if (_index >= _queue.length) {
      await _finishSession();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_queue.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.deckName ?? 'Study')),
        body: const Center(child: Text('No cards to study')),
      );
    }

    if (_index >= _queue.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Done')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle_outline, size: 64),
              const SizedBox(height: 16),
              Text('Reviewed $_reviewed cards'),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Back'),
              ),
            ],
          ),
        ),
      );
    }

    final card = _current!;
    final remaining = _queue.length - _index;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.deckName ?? 'Study'),
            Text(
              '$remaining left · $_reviewed done',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Card(
                child: InkWell(
                  onTap: () => setState(() => _showAnswer = true),
                  borderRadius: BorderRadius.circular(12),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _showAnswer ? card.back : card.front,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (!_showAnswer)
              FilledButton(
                onPressed: () => setState(() => _showAnswer = true),
                child: const Text('Show answer'),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _rate(StudyRating.again),
                      child: const Text('Again'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _rate(StudyRating.good),
                      child: const Text('Good'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () => _rate(StudyRating.easy),
                      child: const Text('Easy'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
