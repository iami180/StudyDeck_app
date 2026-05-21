import '../data/models/flashcard.dart';

enum StudyRating { again, good, easy }

/// Simplified SM-2 scheduling for flashcard review.
class Sm2Scheduler {
  static Flashcard applyRating(Flashcard card, StudyRating rating) {
    var ease = card.easeFactor;
    var interval = card.intervalDays;
    var reps = card.repetitions;

    switch (rating) {
      case StudyRating.again:
        reps = 0;
        interval = 0;
        ease = (ease - 0.2).clamp(1.3, 2.5);
        card.nextReviewAt = DateTime.now();
      case StudyRating.good:
        reps += 1;
        if (reps == 1) {
          interval = 1;
        } else if (reps == 2) {
          interval = 3;
        } else {
          interval = (interval * ease).round().clamp(1, 365);
        }
        card.nextReviewAt = DateTime.now().add(Duration(days: interval));
      case StudyRating.easy:
        reps += 1;
        ease = (ease + 0.15).clamp(1.3, 2.8);
        interval = reps == 1
            ? 2
            : (interval * ease * 1.3).round().clamp(2, 365);
        card.nextReviewAt = DateTime.now().add(Duration(days: interval));
    }

    card.easeFactor = ease;
    card.intervalDays = interval;
    card.repetitions = reps;
    return card;
  }
}
