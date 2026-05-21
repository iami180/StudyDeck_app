# StudyDeck – Google Play release guide

## App identity

| Field | Value |
|-------|-------|
| App name | StudyDeck |
| Package | `com.studydeck.app` |
| Category | Education |

## Short description (80 chars)

Offline flashcards from photos. Free cram & export. One-time Premium.

## Full description

StudyDeck turns your note photos into flashcards — entirely on your phone.

- **On-device OCR** — scan handwritten or printed notes locally
- **Spaced repetition (SM-2)** — Again / Good / Easy scheduling
- **Cram mode** — practice without changing your schedule
- **No account** — data stays on your device

**Free:** 2 decks, 40 new cards per month, unlimited SRS study, cram mode, daily reminder, JSON & Anki CSV export (per deck), scan to new or existing decks, deck search.

**Premium (one-time purchase, no subscription):**
- Unlimited decks and new cards per month
- **Anki CSV import** (unlimited import, no monthly card cap)
- **Export all decks** (full JSON backup)
- **Exam date per deck** — due cards from soonest exams appear first on Today

Quizlet alternative for students who want offline study without a yearly subscription.

## Data safety

No data collected. All OCR and storage on-device.

## Permissions

| Permission | Why |
|------------|-----|
| CAMERA | Scan notes |
| POST_NOTIFICATIONS | Daily study reminder (optional) |
| RECEIVE_BOOT_COMPLETED | Reschedule reminders after reboot |

## In-app product

- ID: `premium_unlock`
- Type: Non-consumable (one-time)

## Release

```bash
flutter build appbundle --release
```

## Keywords

flashcards, spaced repetition, offline study, OCR notes, Quizlet alternative, Anki import, cram mode
