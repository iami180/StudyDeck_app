import 'package:flutter/material.dart';

import '../../data/models/deck.dart';

class ScanTargetResult {
  const ScanTargetResult._({this.deckId, this.deckName});

  const ScanTargetResult.newDeck() : this._();

  const ScanTargetResult.existingDeck(int deckId, String deckName)
      : this._(deckId: deckId, deckName: deckName);

  final int? deckId;
  final String? deckName;

  bool get isExisting => deckId != null;
}

Future<ScanTargetResult?> showScanTargetDialog(
  BuildContext context, {
  required List<Deck> decks,
}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text('Save scan to', style: Theme.of(ctx).textTheme.titleLarge),
          ),
          ListTile(
            leading: const Icon(Icons.create_new_folder_outlined),
            title: const Text('New deck'),
            onTap: () => Navigator.pop(ctx, 'new'),
          ),
          ListTile(
            leading: Icon(
              Icons.playlist_add,
              color: decks.isNotEmpty ? null : Theme.of(ctx).disabledColor,
            ),
            title: const Text('Add to existing deck'),
            subtitle: Text(
              decks.isEmpty ? 'Create a deck first' : 'Append cards to one deck',
            ),
            enabled: decks.isNotEmpty,
            onTap: decks.isNotEmpty
                ? () => Navigator.pop(ctx, 'existing')
                : null,
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  if (choice == null) return null;
  if (choice == 'new') return const ScanTargetResult.newDeck();
  if (choice == 'existing') {
    if (!context.mounted) return null;
    final deck = await showDialog<Deck>(
      context: context,
      builder: (dCtx) => SimpleDialog(
        title: const Text('Choose deck'),
        children: [
          for (final d in decks)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dCtx, d),
              child: Text(d.name),
            ),
        ],
      ),
    );
    if (deck?.id == null) return null;
    return ScanTargetResult.existingDeck(deck!.id!, deck.name);
  }
  return null;
}
