import 'package:flutter_test/flutter_test.dart';
import 'package:snapledger/core/note_card_extractor.dart';

void main() {
  test('StudyDeck note extractor smoke test', () {
    final cards = NoteCardExtractor.extract('DNA: genetic material');
    expect(cards, isNotEmpty);
  });
}
