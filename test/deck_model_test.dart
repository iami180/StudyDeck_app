import 'package:flutter_test/flutter_test.dart';
import 'package:snapledger/data/models/deck.dart';

void main() {
  test('Deck examDate round-trips through toMap/fromMap', () {
    final exam = DateTime(2026, 6, 15);
    final deck = Deck(
      id: 1,
      name: 'History',
      createdAt: DateTime(2026, 1, 1),
      examDate: exam,
    );
    final restored = Deck.fromMap(deck.toMap());
    expect(restored.examDate, exam);
  });

  test('Deck without examDate omits field in map', () {
    final deck = Deck(id: 1, name: 'Math', createdAt: DateTime(2026, 1, 1));
    expect(deck.toMap().containsKey('examDate'), isFalse);
    expect(Deck.fromMap(deck.toMap()).examDate, isNull);
  });
}
