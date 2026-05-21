import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../core/constants.dart';
import '../../core/note_card_extractor.dart';
import '../../data/models/deck.dart';
import '../../data/models/flashcard.dart';
import '../../core/paywall_helper.dart';

class ConfirmCardsScreen extends StatefulWidget {
  const ConfirmCardsScreen({
    super.key,
    this.imageRelativePath,
    required this.extracted,
    this.existingDeckId,
    this.existingDeckName,
    this.importDeckName,
    this.skipMonthlyLimit = false,
  });

  final String? imageRelativePath;
  final String? importDeckName;
  final List<ExtractedCard> extracted;
  final int? existingDeckId;
  final String? existingDeckName;
  final bool skipMonthlyLimit;

  bool get addingToExisting => existingDeckId != null;

  @override
  State<ConfirmCardsScreen> createState() => _ConfirmCardsScreenState();
}

class _DraftCard {
  _DraftCard({
    required this.id,
    required String front,
    required String back,
    this.confidence,
  })  : frontCtrl = TextEditingController(text: front),
        backCtrl = TextEditingController(text: back);

  final int id;
  final TextEditingController frontCtrl;
  final TextEditingController backCtrl;
  CardConfidence? confidence;

  void dispose() {
    frontCtrl.dispose();
    backCtrl.dispose();
  }
}

class _EditableDraftCard extends StatelessWidget {
  const _EditableDraftCard({
    super.key,
    required this.draft,
    required this.onDelete,
    required this.confidenceColor,
  });

  final _DraftCard draft;
  final VoidCallback onDelete;
  final Color? confidenceColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: confidenceColor,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            TextField(
              decoration: const InputDecoration(labelText: 'Front (question)'),
              controller: draft.frontCtrl,
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(labelText: 'Back (answer)'),
              controller: draft.backCtrl,
              maxLines: 3,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmCardsScreenState extends State<ConfirmCardsScreen> {
  late List<_DraftCard> _drafts;
  final _deckNameCtrl = TextEditingController(text: 'New deck');
  String? _imageFullPath;
  bool _saving = false;
  int _nextDraftId = 0;

  @override
  void initState() {
    super.initState();
    if (widget.existingDeckName != null) {
      _deckNameCtrl.text = widget.existingDeckName!;
    } else if (widget.importDeckName != null) {
      _deckNameCtrl.text = widget.importDeckName!;
    }
    _drafts = widget.extracted
        .map(
          (e) => _DraftCard(
            id: _nextDraftId++,
            front: e.front,
            back: e.back,
            confidence: e.confidence,
          ),
        )
        .toList();
    if (widget.imageRelativePath != null) _loadImage();
  }

  Future<void> _loadImage() async {
    final rel = widget.imageRelativePath;
    if (rel == null) return;
    final path = await context.read<AppState>().images.fullPath(rel);
    if (mounted) setState(() => _imageFullPath = path);
  }

  @override
  void dispose() {
    _deckNameCtrl.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  Color? _confidenceColor(BuildContext context, CardConfidence? c) {
    if (c != CardConfidence.low) return null;
    return Theme.of(context).colorScheme.tertiaryContainer;
  }

  void _addCard() {
    setState(() {
      _drafts.add(
        _DraftCard(id: _nextDraftId++, front: '', back: '', confidence: CardConfidence.low),
      );
    });
  }

  void _removeCard(int index) {
    final removed = _drafts.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _save() async {
    final adding = widget.addingToExisting;
    final name = adding ? widget.existingDeckName! : _deckNameCtrl.text.trim();
    if (!adding && name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a deck name')),
      );
      return;
    }

    final valid = _drafts
        .where(
          (d) =>
              d.frontCtrl.text.trim().isNotEmpty &&
              d.backCtrl.text.trim().isNotEmpty,
        )
        .toList();
    if (valid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one card with front and back')),
      );
      return;
    }

    final state = context.read<AppState>();
    if (!widget.skipMonthlyLimit && !state.prefs.canAddCards(valid.length)) {
      final need = valid.length - state.prefs.cardsRemainingThisMonth();
      await openPaywall(
        context,
        reason:
            'You need $need more card${need == 1 ? '' : 's'} this month. Free limit is ${AppConstants.freeMonthlyCardLimit}.',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      late final int deckId;
      if (adding) {
        deckId = widget.existingDeckId!;
      } else {
        final deck = await state.decks.save(
          Deck(
            name: name,
            createdAt: DateTime.now(),
            coverImagePath: widget.imageRelativePath,
          ),
        );
        deckId = deck.id!;
      }
      for (final d in valid) {
        await state.cards.save(
          Flashcard(
            deckId: deckId,
            front: d.frontCtrl.text.trim(),
            back: d.backCtrl.text.trim(),
            createdAt: DateTime.now(),
          ),
        );
      }
      if (!widget.skipMonthlyLimit) {
        await state.prefs.addCardsCreated(valid.length);
      }
      await state.refresh();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            adding
                ? 'Added ${valid.length} cards to "$name"'
                : 'Saved ${valid.length} cards to "$name"',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm cards')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_imageFullPath != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(_imageFullPath!),
                height: 120,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
          const SizedBox(height: 12),
          if (widget.addingToExisting)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.layers),
              title: Text(widget.existingDeckName ?? 'Deck'),
              subtitle: const Text('Adding cards to this deck'),
            )
          else
            TextField(
              controller: _deckNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Deck name',
                border: OutlineInputBorder(),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            AppConstants.studyDisclaimer,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${_drafts.length} cards', style: Theme.of(context).textTheme.titleMedium),
              TextButton.icon(
                onPressed: _addCard,
                icon: const Icon(Icons.add),
                label: const Text('Add card'),
              ),
            ],
          ),
          for (final d in _drafts)
            _EditableDraftCard(
              key: ValueKey(d.id),
              draft: d,
              confidenceColor: _confidenceColor(context, d.confidence),
              onDelete: () => _removeCard(_drafts.indexOf(d)),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.addingToExisting ? 'Add cards' : 'Save deck'),
          ),
        ],
      ),
    );
  }
}
