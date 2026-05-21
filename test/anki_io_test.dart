import 'package:flutter_test/flutter_test.dart';
import 'package:snapledger/core/anki_io.dart';

void main() {
  test('parses Anki-style CSV', () {
    const csv = '''
front,back
What is DNA?,Genetic material
Mitosis,Cell division
''';
    final cards = AnkiIo.parseCsv(csv);
    expect(cards.length, 2);
    expect(cards.first.front, contains('DNA'));
  });
}
