import 'package:hive_flutter/hive_flutter.dart';

import '../models/flashcard.dart';

class CardRepository {
  CardRepository(this._box);

  final Box<Map> _box;
  int _nextId = 1;

  static const _boxName = 'flashcards';

  static Future<CardRepository> open() async {
    final box = await Hive.openBox<Map>(_boxName);
    final repo = CardRepository(box);
    repo._initNextId();
    return repo;
  }

  void _initNextId() {
    var max = 0;
    for (final key in _box.keys) {
      final id = key is int ? key : int.tryParse(key.toString()) ?? 0;
      if (id > max) max = id;
    }
    _nextId = max + 1;
  }

  Future<Flashcard> save(Flashcard card) async {
    final id = card.id ?? _nextId++;
    card.id = id;
    await _box.put(id, card.toMap());
    return card;
  }

  Future<void> delete(int id) async {
    await _box.delete(id);
  }

  Future<void> deleteByDeckId(int deckId) async {
    final toDelete = <int>[];
    for (final key in _box.keys) {
      final m = _box.get(key);
      if (m != null && m['deckId'] == deckId) {
        toDelete.add(key is int ? key : int.parse(key.toString()));
      }
    }
    for (final id in toDelete) {
      await _box.delete(id);
    }
  }

  Future<Flashcard?> getById(int id) async {
    final m = _box.get(id);
    if (m == null) return null;
    return Flashcard.fromMap(m);
  }

  Future<List<Flashcard>> forDeck(int deckId) async {
    return _box.values
        .map((m) => Flashcard.fromMap(m))
        .where((c) => c.deckId == deckId)
        .toList();
  }

  Future<List<Flashcard>> all() async {
    return _box.values.map((m) => Flashcard.fromMap(m)).toList();
  }

  Future<List<Flashcard>> dueNow() async {
    final now = DateTime.now();
    return _box.values
        .map((m) => Flashcard.fromMap(m))
        .where((c) => !c.nextReviewAt.isAfter(now))
        .toList()
      ..sort((a, b) => a.nextReviewAt.compareTo(b.nextReviewAt));
  }

  Future<int> count() async => _box.length;

  Future<int> countForDeck(int deckId) async {
    return (await forDeck(deckId)).length;
  }

  Future<void> deleteAll() async {
    await _box.clear();
    _nextId = 1;
  }

  Future<double> masteryForDeck(int deckId) async {
    final cards = await forDeck(deckId);
    if (cards.isEmpty) return 0;
    final mature = cards.where((c) => c.intervalDays >= 21).length;
    return mature / cards.length;
  }
}
