import 'package:flutter_test/flutter_test.dart';
import 'package:snapledger/core/export_service.dart';
import 'package:snapledger/data/models/deck.dart';
import 'package:snapledger/data/models/flashcard.dart';

void main() {
  test('buildDeckJson includes deck and cards', () {
    final deck = Deck(id: 1, name: 'Bio', createdAt: DateTime(2026, 1, 1));
    final cards = [
      Flashcard(
        id: 10,
        deckId: 1,
        front: 'Q',
        back: 'A',
        createdAt: DateTime(2026, 1, 2),
      ),
    ];
    final json = ExportService.buildDeckJson(deck, cards);
    expect(json['deck'], isA<Map>());
    expect(json['cards'], hasLength(1));
  });

  test('buildAllDecksJson writes versioned full backup structure', () {
    final deck = Deck(id: 1, name: 'Bio', createdAt: DateTime(2026, 1, 1));
    final cards = [
      Flashcard(
        id: 10,
        deckId: 1,
        front: 'Q',
        back: 'A',
        createdAt: DateTime(2026, 1, 2),
      ),
    ];
    final json = ExportService.buildAllDecksJson([deck], cards);
    expect(json['version'], 1);
    expect(json['decks'], hasLength(1));
    final first = json['decks'][0] as Map<String, dynamic>;
    expect(first['cards'], hasLength(1));
  });
}
