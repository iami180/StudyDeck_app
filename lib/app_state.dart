import 'package:flutter/foundation.dart';

import 'core/billing_service.dart';
import 'core/image_storage.dart';
import 'core/notification_service.dart';
import 'core/ocr_service.dart';
import 'core/preferences_service.dart';
import 'data/repositories/card_repository.dart';
import 'data/repositories/deck_repository.dart';

class AppState extends ChangeNotifier {
  AppState({
    required this.prefs,
    required this.decks,
    required this.cards,
    required this.ocr,
    required this.images,
    required this.billing,
    required this.notifications,
  });

  final PreferencesService prefs;
  final DeckRepository decks;
  final CardRepository cards;
  final OcrService ocr;
  final ImageStorage images;
  final BillingService billing;
  final NotificationService notifications;

  Future<void> refresh() async {
    notifyListeners();
  }
}
