class Deck {
  Deck({
    this.id,
    required this.name,
    required this.createdAt,
    this.coverImagePath,
    this.examDate,
  });

  int? id;
  String name;
  DateTime createdAt;
  String? coverImagePath;
  DateTime? examDate;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'coverImagePath': coverImagePath,
        if (examDate != null) 'examDate': examDate!.millisecondsSinceEpoch,
      };

  factory Deck.fromMap(Map<dynamic, dynamic> map) {
    final examMs = map['examDate'] as int?;
    return Deck(
      id: map['id'] as int?,
      name: map['name'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      coverImagePath: map['coverImagePath'] as String?,
      examDate:
          examMs != null ? DateTime.fromMillisecondsSinceEpoch(examMs) : null,
    );
  }
}
