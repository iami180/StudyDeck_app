import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../data/models/deck.dart';
import '../data/models/flashcard.dart';

class ExportService {
  static Map<String, dynamic> buildDeckJson(Deck deck, List<Flashcard> cards) {
    return {
      'deck': deck.toMap(),
      'cards': cards.map((c) => c.toMap()).toList(),
    };
  }

  static Map<String, dynamic> buildAllDecksJson(
    List<Deck> decks,
    List<Flashcard> cards,
  ) {
    final byDeck = <int, List<Flashcard>>{};
    for (final c in cards) {
      byDeck.putIfAbsent(c.deckId, () => []).add(c);
    }
    return {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'decks': decks
          .map(
            (d) => {
              'deck': d.toMap(),
              'cards': (byDeck[d.id] ?? []).map((c) => c.toMap()).toList(),
            },
          )
          .toList(),
    };
  }

  Future<File> exportDeckJson(Deck deck, List<Flashcard> cards) async {
    final data = buildDeckJson(deck, cards);
    final dir = await getTemporaryDirectory();
    final safeName = deck.name.replaceAll(RegExp(r'[^\w\s-]'), '').trim();
    final file = File(
      '${dir.path}/studydeck_${safeName}_${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    return file;
  }

  Future<File> exportAllDecksJson(
    List<Deck> decks,
    List<Flashcard> cards,
  ) async {
    final data = buildAllDecksJson(decks, cards);
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/studydeck_full_backup_${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    return file;
  }

  Future<File> exportDeckCsv(Deck deck, List<Flashcard> cards) async {
    final buffer = StringBuffer('deck,front,back\n');
    for (final c in cards) {
      buffer.writeln(
        '"${deck.name.replaceAll('"', '""')}",'
        '"${c.front.replaceAll('"', '""')}",'
        '"${c.back.replaceAll('"', '""')}"',
      );
    }
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/studydeck_export_${DateTime.now().millisecondsSinceEpoch}.csv',
    );
    await file.writeAsString(buffer.toString());
    return file;
  }
}
