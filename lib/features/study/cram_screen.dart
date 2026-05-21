import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../data/models/flashcard.dart';

/// Practice mode: random order, no SM-2 schedule updates.
class CramScreen extends StatefulWidget {
  const CramScreen({
    super.key,
    required this.cardIds,
    this.deckName,
  });

  final List<int> cardIds;
  final String? deckName;

  @override
  State<CramScreen> createState() => _CramScreenState();
}

class _CramScreenState extends State<CramScreen> {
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
    cards.shuffle(Random());
    if (mounted) {
      setState(() {
        _queue = cards;
        _loading = false;
      });
    }
  }

  Flashcard? get _current =>
      _index < _queue.length ? _queue[_index] : null;

  Future<void> _recordProgress() async {
    if (_sessionRecorded) return;
    final state = context.read<AppState>();
    await state.prefs.recordStudySession();
    _sessionRecorded = true;
  }

  Future<void> _finishSession() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Cram complete · $_reviewed cards practiced')),
    );
    Navigator.pop(context, true);
  }

  Future<void> _again() async {
    final card = _current;
    if (card == null) return;

    final state = context.read<AppState>();
    await _recordProgress();
    await state.prefs.addCardsStudied(1);
    await state.refresh();

    setState(() {
      _reviewed++;
      _showAnswer = false;
      final requeue = _queue.removeAt(_index);
      final insertAt = (_index + 1).clamp(0, _queue.length);
      _queue.insert(insertAt, requeue);
    });

    if (_index >= _queue.length) {
      await _finishSession();
    }
  }

  Future<void> _gotIt() async {
    if (_current == null) return;

    final state = context.read<AppState>();
    await _recordProgress();
    await state.prefs.addCardsStudied(1);
    await state.refresh();

    setState(() {
      _reviewed++;
      _showAnswer = false;
      _index++;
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
        appBar: AppBar(title: Text(widget.deckName ?? 'Cram')),
        body: const Center(child: Text('No cards to practice')),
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
              Text('Practiced $_reviewed cards'),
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
            Text(widget.deckName ?? 'Cram'),
            Text(
              'Practice · $remaining left',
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
            Text(
              'Cram mode does not change your review schedule.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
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
                      onPressed: _again,
                      child: const Text('Again'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _gotIt,
                      child: const Text('Got it'),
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
