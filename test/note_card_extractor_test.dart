import 'package:flutter_test/flutter_test.dart';
import 'package:snapledger/core/note_card_extractor.dart';

void main() {
  group('NoteCardExtractor', () {
    test('extracts colon pairs', () {
      const text = '''
Photosynthesis: process plants use to convert light to energy
Mitochondria: powerhouse of the cell
''';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.length, greaterThanOrEqualTo(2));
      expect(cards.any((c) => c.front.contains('Photosynthesis')), isTrue);
      expect(cards.first.confidence, CardConfidence.high);
    });

    test('extracts question lines', () {
      const text = '''
What is Newton's first law?
An object in motion stays in motion.
''';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.any((c) => c.front.contains('?')), isTrue);
    });

    test('extracts bullet blocks', () {
      const text = '''
- Cell membrane
Controls what enters and exits the cell
- Nucleus
Contains genetic material
''';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.any((c) => c.front.contains('Cell membrane')), isTrue);
    });

    test('extracts dash pairs', () {
      const text = 'HTTP – Hypertext Transfer Protocol';
      final cards = NoteCardExtractor.extract(text);
      expect(cards, isNotEmpty);
      expect(cards.first.front, contains('HTTP'));
    });

    test('extracts definition is-pattern', () {
      const text = 'Osmosis is movement of water across a membrane';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.any((c) => c.front.toLowerCase().contains('osmosis')), isTrue);
    });

    test('extracts numbered list title and body', () {
      const text = '''
1. World War I
Started in 1914 after assassination of Archduke
2. Treaty of Versailles
Signed in 1919
''';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.length, greaterThanOrEqualTo(1));
    });

    test('handles empty input', () {
      expect(NoteCardExtractor.extract(''), isEmpty);
      expect(NoteCardExtractor.extract('   \n  '), isEmpty);
    });

    test('deduplicates identical cards', () {
      const text = '''
Term: Definition
Term: Definition
''';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.length, 1);
    });

    test('limits to 30 cards', () {
      final buffer = StringBuffer();
      for (var i = 0; i < 50; i++) {
        buffer.writeln('Term$i: Definition$i');
      }
      final cards = NoteCardExtractor.extract(buffer.toString());
      expect(cards.length, lessThanOrEqualTo(30));
    });

    test('extracts multi-line colon definition', () {
      const text = 'DNA: Deoxyribonucleic acid stores genetic information';
      final cards = NoteCardExtractor.extract(text);
      expect(cards.first.back, contains('genetic'));
    });
  });
}
