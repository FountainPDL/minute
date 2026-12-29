# Requirements status (version 0.1.0)

Measured against "MINUTE Master Product and Build Prompt v1.0". The release
checklist (section 23) is **not** met. This is the offline first stage.

## Built
- Navigation: Home, Tools, Daily, Progress, Profile; phone and wide layouts
- Utility tools across maths, money, time, conversion, text, daily life, health,
  travel, developer and games; search with simple natural-language answers
- Favourites, recents, saved results, copy, export and delete of data
- Daily Drop (five types, five difficulties, deterministic), XP, levels,
  streaks, achievements, personal records
- Light, dark and system themes; first-launch intro; Ministry attribution

## Not built yet
| Area | Needs |
|---|---|
| Accounts, sync, friends, groups, leaderboards, challenge links | Hosted backend and database, moderation |
| Subscriptions, adverts | Store developer accounts, ad network, legal policies |
| Admin dashboard, analytics, push, crash reporting | Hosted services |
| Live currency rates | A rates provider |
| PDF, image, QR, barcode, OCR tools; document scanner | Native plugins, device testing |
| Translation, speech to text, text to speech | External or platform services |
| Flashcards, spelling, vocabulary, word search, trivia sets | Content |
| Languages other than English, right-to-left | Localisation layer and reviewers |
| Daylight-saving aware world clock | Time-zone database |
| Background alarms and reminders | Notification plugin |
| Missions, weekly and seasonal events, streak recovery, haptics settings, share cards, native share sheet | Further work |

Partial: the accessibility, performance, security and store-compliance reviews
in section 23 have not been done.

## Deviations from the brief
- **Web uses Flutter Web, not Next.js**, so one codebase serves every platform.
  Revisit when public, indexable challenge pages are built.
- **No NestJS/PostgreSQL/Redis backend yet**; nothing in this stage needs it.
- **Friends tab is hidden**, because the brief forbids placeholder screens.
- **XP is local**, not a server ledger, so it must not feed any leaderboard.
- The Daily Drop knowledge questions should get an editorial review.
