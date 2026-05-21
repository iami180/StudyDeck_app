import 'package:shared_preferences/shared_preferences.dart';

import 'constants.dart';

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static Future<PreferencesService> create() async {
    return PreferencesService(await SharedPreferences.getInstance());
  }

  bool get onboardingDone =>
      _prefs.getBool(AppConstants.prefsOnboardingDone) ?? false;

  Future<void> setOnboardingDone() =>
      _prefs.setBool(AppConstants.prefsOnboardingDone, true);

  bool get isPremium => _prefs.getBool(AppConstants.prefsPremium) ?? false;

  Future<void> setPremium(bool value) =>
      _prefs.setBool(AppConstants.prefsPremium, value);

  String _monthKey(DateTime d) =>
      '${AppConstants.prefsCardsCountPrefix}${d.year}_${d.month}';

  int cardsCreatedThisMonth() {
    final key = _monthKey(DateTime.now());
    return _prefs.getInt(key) ?? 0;
  }

  Future<void> addCardsCreated(int count) async {
    final key = _monthKey(DateTime.now());
    await _prefs.setInt(key, cardsCreatedThisMonth() + count);
  }

  bool canCreateDeck(int currentDeckCount) =>
      isPremium || currentDeckCount < AppConstants.freeMaxDecks;

  bool canAddCards(int countToAdd) =>
      isPremium ||
      cardsCreatedThisMonth() + countToAdd <=
          AppConstants.freeMonthlyCardLimit;

  int cardsRemainingThisMonth() {
    if (isPremium) return -1;
    return (AppConstants.freeMonthlyCardLimit - cardsCreatedThisMonth())
        .clamp(0, AppConstants.freeMonthlyCardLimit);
  }

  int get studyStreak => _prefs.getInt(AppConstants.prefsStudyStreak) ?? 0;

  String _weekKey(DateTime d) {
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return '${AppConstants.prefsStudiedWeekPrefix}${monday.year}_${monday.month}_${monday.day}';
  }

  int cardsStudiedThisWeek() {
    return _prefs.getInt(_weekKey(DateTime.now())) ?? 0;
  }

  Future<void> addCardsStudied(int count) async {
    final key = _weekKey(DateTime.now());
    await _prefs.setInt(key, cardsStudiedThisWeek() + count);
  }

  bool get reminderEnabled =>
      _prefs.getBool(AppConstants.prefsReminderEnabled) ?? false;

  int get reminderHour => _prefs.getInt(AppConstants.prefsReminderHour) ?? 18;

  int get reminderMinute =>
      _prefs.getInt(AppConstants.prefsReminderMinute) ?? 0;

  Future<void> setReminder({required bool enabled, int? hour, int? minute}) async {
    await _prefs.setBool(AppConstants.prefsReminderEnabled, enabled);
    if (hour != null) await _prefs.setInt(AppConstants.prefsReminderHour, hour);
    if (minute != null) {
      await _prefs.setInt(AppConstants.prefsReminderMinute, minute);
    }
  }

  Future<void> recordStudySession() async {
    final today = _dateOnly(DateTime.now());
    final lastKey = AppConstants.prefsLastStudyDate;
    final lastMs = _prefs.getInt(lastKey);
    var streak = studyStreak;

    if (lastMs == null) {
      streak = 1;
    } else {
      final last = _dateOnly(DateTime.fromMillisecondsSinceEpoch(lastMs));
      final diff = today.difference(last).inDays;
      if (diff == 0) {
        // same day
      } else if (diff == 1) {
        streak += 1;
      } else {
        streak = 1;
      }
    }

    await _prefs.setInt(lastKey, today.millisecondsSinceEpoch);
    await _prefs.setInt(AppConstants.prefsStudyStreak, streak);
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Future<void> resetOnboarding() =>
      _prefs.remove(AppConstants.prefsOnboardingDone);

  Future<void> resetStudyProgress() async {
    await _prefs.remove(AppConstants.prefsLastStudyDate);
    await _prefs.remove(AppConstants.prefsStudyStreak);
  }
}
