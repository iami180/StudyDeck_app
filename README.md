# StudyDeck

Turn note photos into offline flashcards with spaced repetition (SM-2). Built for Google Play — Education category.

## Features

- Scan handwritten or printed notes (on-device ML Kit OCR)
- Auto-suggest Q/A flashcards with edit-before-save
- SM-2 spaced repetition + **free cram mode**
- Deck search, study streak, weekly stats
- **Free:** 2 decks, 40 new cards/month, reminders, JSON/Anki export, scan to existing decks
- **Premium (one-time IAP):** unlimited decks/cards, Anki import, full JSON backup, exam dates

## Setup

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter test
```

## Release

See [docs/PLAY_STORE.md](docs/PLAY_STORE.md).

```bash
flutter build appbundle --release
```

## Play Console IAP

Non-consumable product ID: `premium_unlock`
