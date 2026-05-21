import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/anki_io.dart';
import '../../core/constants.dart';
import '../../core/paywall_helper.dart';
import '../../data/models/deck.dart';
import '../../data/models/flashcard.dart';
import '../cards/add_card_dialog.dart';
import '../study/cram_screen.dart';
import '../study/study_screen.dart';

class DeckDetailScreen extends StatefulWidget {
  const DeckDetailScreen({super.key, required this.deckId});

  final int deckId;

  @override
  State<DeckDetailScreen> createState() => _DeckDetailScreenState();
}

class _DeckDetailScreenState extends State<DeckDetailScreen> {
  Deck? _deck;
  List<Flashcard> _cards = [];
  String? _coverPath;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Flashcard> get _filteredCards {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _cards;
    return _cards.where((c) {
      return c.front.toLowerCase().contains(q) ||
          c.back.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final deck = await state.decks.getById(widget.deckId);
    final cards = await state.cards.forDeck(widget.deckId);
    String? cover;
    if (deck?.coverImagePath != null) {
      final full = await state.images.fullPath(deck!.coverImagePath!);
      final file = File(full);
      if (await file.exists()) cover = full;
    }
    if (mounted) {
      setState(() {
        _deck = deck;
        _cards = cards;
        _coverPath = cover;
      });
    }
  }

  Future<void> _addCard() async {
    final result = await showAddCardDialog(context);
    if (result == null || !mounted) return;

    final state = context.read<AppState>();
    if (!state.prefs.canAddCards(1)) {
      await openPaywall(
        context,
        reason:
            'Free plan allows ${AppConstants.freeMonthlyCardLimit} new cards per month.',
      );
      return;
    }

    await state.cards.save(
      Flashcard(
        deckId: widget.deckId,
        front: result.front,
        back: result.back,
        createdAt: DateTime.now(),
      ),
    );
    await state.prefs.addCardsCreated(1);
    await state.refresh();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Card added')),
      );
      _load();
    }
  }

  Future<void> _setExamDate() async {
    final deck = _deck;
    if (deck == null) return;
    final state = context.read<AppState>();
    if (!state.prefs.isPremium) {
      await openPaywall(
        context,
        reason: 'Exam date scheduling is a Premium feature.',
      );
      return;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: deck.examDate ?? DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked == null || !mounted) return;

    deck.examDate = picked;
    await state.decks.save(deck);
    await state.refresh();
    _load();
  }

  Future<void> _clearExamDate() async {
    final deck = _deck;
    if (deck == null || deck.examDate == null) return;
    final state = context.read<AppState>();
    if (!state.prefs.isPremium) return;

    deck.examDate = null;
    await state.decks.save(deck);
    await state.refresh();
    _load();
  }

  Future<void> _deleteDeck() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete deck?'),
        content: const Text('All cards in this deck will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final state = context.read<AppState>();
    if (_deck?.coverImagePath != null) {
      await state.images.deleteIfExists(_deck!.coverImagePath);
    }
    await state.cards.deleteByDeckId(widget.deckId);
    await state.decks.delete(widget.deckId);
    if (mounted) Navigator.pop(context, true);
  }

  String _examSubtitle(Deck deck) {
    if (deck.examDate == null) return 'No exam date set';
    final days = deck.examDate!.difference(DateTime.now()).inDays;
    final date =
        '${deck.examDate!.year}-${deck.examDate!.month.toString().padLeft(2, '0')}-${deck.examDate!.day.toString().padLeft(2, '0')}';
    if (days < 0) return 'Exam was $date';
    if (days == 0) return 'Exam today ($date)';
    return 'Exam in $days days ($date)';
  }

  @override
  Widget build(BuildContext context) {
    final deck = _deck;
    if (deck == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final prefs = context.watch<AppState>().prefs;
    final filtered = _filteredCards;
    final cardIds = _cards.map((c) => c.id!).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(deck.name),
        actions: [
          IconButton(icon: const Icon(Icons.delete_outline), onPressed: _deleteDeck),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCard,
        icon: const Icon(Icons.add),
        label: const Text('Add card'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          if (_coverPath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(File(_coverPath!), height: 120, fit: BoxFit.cover),
            )
          else
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.layers_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: const Text('Exam date'),
            subtitle: Text(_examSubtitle(deck)),
            trailing: prefs.isPremium
                ? (deck.examDate != null
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearExamDate,
                      )
                    : null)
                : const Icon(Icons.lock_outline, size: 18),
            onTap: _setExamDate,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _cards.isEmpty
                      ? null
                      : () async {
                          await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => StudyScreen(
                                cardIds: cardIds,
                                deckName: deck.name,
                              ),
                            ),
                          );
                          _load();
                        },
                  icon: const Icon(Icons.school),
                  label: const Text('Study (SRS)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _cards.isEmpty
                      ? null
                      : () async {
                          await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => CramScreen(
                                cardIds: cardIds,
                                deckName: deck.name,
                              ),
                            ),
                          );
                          _load();
                        },
                  icon: const Icon(Icons.bolt_outlined),
                  label: const Text('Cram'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _cards.isEmpty
                ? null
                : () async {
                    final file = await AnkiIo.writeAnkiCsv(
                      cards: _cards
                          .map((c) => (front: c.front, back: c.back))
                          .toList(),
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Anki CSV: ${file.path}')),
                      );
                    }
                  },
            icon: const Icon(Icons.upload),
            label: const Text('Export Anki CSV'),
          ),
          const SizedBox(height: 16),
          SearchBar(
            hintText: 'Search cards',
            onChanged: (v) => setState(() => _searchQuery = v),
            leading: const Icon(Icons.search),
          ),
          const SizedBox(height: 12),
          Text(
            'Cards (${filtered.length}${_searchQuery.isNotEmpty ? ' of ${_cards.length}' : ''})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (_cards.isEmpty)
            Text(
              'No cards yet. Tap Add card below.',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            )
          else if (filtered.isEmpty)
            Text(
              'No cards match your search.',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ...filtered.map(
            (c) => Card(
              child: ListTile(
                title: Text(c.front, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(c.back, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
