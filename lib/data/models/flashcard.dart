class Flashcard {
  Flashcard({
    this.id,
    required this.deckId,
    required this.front,
    required this.back,
    required this.createdAt,
    DateTime? nextReviewAt,
    this.intervalDays = 0,
    this.easeFactor = 2.5,
    this.repetitions = 0,
  }) : nextReviewAt = nextReviewAt ?? DateTime.now();

  int? id;
  int deckId;
  String front;
  String back;
  DateTime createdAt;
  DateTime nextReviewAt;
  int intervalDays;
  double easeFactor;
  int repetitions;

  bool get isDue => !nextReviewAt.isAfter(DateTime.now());

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'deckId': deckId,
        'front': front,
        'back': back,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'nextReviewAt': nextReviewAt.millisecondsSinceEpoch,
        'intervalDays': intervalDays,
        'easeFactor': easeFactor,
        'repetitions': repetitions,
      };

  factory Flashcard.fromMap(Map<dynamic, dynamic> map) {
    return Flashcard(
      id: map['id'] as int?,
      deckId: map['deckId'] as int,
      front: map['front'] as String,
      back: map['back'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      nextReviewAt:
          DateTime.fromMillisecondsSinceEpoch(map['nextReviewAt'] as int),
      intervalDays: map['intervalDays'] as int? ?? 0,
      easeFactor: (map['easeFactor'] as num?)?.toDouble() ?? 2.5,
      repetitions: map['repetitions'] as int? ?? 0,
    );
  }
}
