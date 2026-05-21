import 'package:hive_flutter/hive_flutter.dart';

import '../models/deck.dart';

class DeckRepository {
  DeckRepository(this._box);

  final Box<Map> _box;
  int _nextId = 1;

  static const _boxName = 'decks';

  static Future<DeckRepository> open() async {
    await Hive.initFlutter();
    final box = await Hive.openBox<Map>(_boxName);
    final repo = DeckRepository(box);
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

  Future<Deck> save(Deck deck) async {
    final id = deck.id ?? _nextId++;
    deck.id = id;
    await _box.put(id, deck.toMap());
    return deck;
  }

  Future<void> delete(int id) async {
    await _box.delete(id);
  }

  Future<Deck?> getById(int id) async {
    final m = _box.get(id);
    if (m == null) return null;
    return Deck.fromMap(m);
  }

  Future<List<Deck>> allSortedByCreated() async {
    final list = _box.values.map((m) => Deck.fromMap(m)).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<int> count() async => _box.length;

  Future<void> deleteAll() async {
    await _box.clear();
    _nextId = 1;
  }
}
