import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'note_card_extractor.dart';

/// Anki-compatible two-column CSV (front, back).
class AnkiIo {
  static const headerFront = 'front';
  static const headerBack = 'back';

  static List<ExtractedCard> parseCsv(String content) {
    final lines = content.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty);
    final cards = <ExtractedCard>[];
    var started = false;

    for (final line in lines) {
      final row = _parseCsvLine(line);
      if (row.length < 2) continue;

      final a = row[0].trim();
      final b = row[1].trim();
      if (!started) {
        started = true;
        if (a.toLowerCase() == headerFront && b.toLowerCase() == headerBack) {
          continue;
        }
        if (a.toLowerCase() == 'deck') continue;
      }
      if (a.isEmpty || b.isEmpty) continue;
      cards.add(ExtractedCard(front: a, back: b, confidence: CardConfidence.high));
    }
    return cards;
  }

  static List<String> _parseCsvLine(String line) {
    final result = <String>[];
    final buf = StringBuffer();
    var inQuotes = false;
    for (var i = 0; i < line.length; i++) {
      final c = line[i];
      if (c == '"') {
        if (inQuotes && i + 1 < line.length && line[i + 1] == '"') {
          buf.write('"');
          i++;
        } else {
          inQuotes = !inQuotes;
        }
      } else if (c == ',' && !inQuotes) {
        result.add(buf.toString());
        buf.clear();
      } else {
        buf.write(c);
      }
    }
    result.add(buf.toString());
    return result;
  }

  static Future<File> writeAnkiCsv({
    required List<({String front, String back})> cards,
  }) async {
    final buffer = StringBuffer('front,back\n');
    for (final c in cards) {
      buffer.writeln(
        '"${c.front.replaceAll('"', '""')}","${c.back.replaceAll('"', '""')}"',
      );
    }
    final dir = await getTemporaryDirectory();
    return File(
      '${dir.path}/studydeck_anki_${DateTime.now().millisecondsSinceEpoch}.csv',
    )..writeAsStringSync(buffer.toString());
  }
}
