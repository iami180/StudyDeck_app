import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'app_state.dart';
import 'core/billing_service.dart';
import 'core/image_storage.dart';
import 'core/notification_service.dart';
import 'core/ocr_service.dart';
import 'core/preferences_service.dart';
import 'data/repositories/card_repository.dart';
import 'data/repositories/deck_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.initializeTimezone();

  final prefs = await PreferencesService.create();
  final decks = await DeckRepository.open();
  final cards = await CardRepository.open();
  final ocr = OcrService();
  final images = ImageStorage();
  final notifications = NotificationService(cards, prefs);
  await notifications.initialize();

  final billing = BillingService(
    prefs,
    onPremiumUnlocked: notifications.updateFromPrefs,
  );
  await billing.initialize();

  final state = AppState(
    prefs: prefs,
    decks: decks,
    cards: cards,
    ocr: ocr,
    images: images,
    billing: billing,
    notifications: notifications,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<BillingService>.value(value: billing),
      ],
      child: const StudyDeckApp(),
    ),
  );
}
