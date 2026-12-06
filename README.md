# QuizRush

A Flutter timed-trivia app: pick a category and difficulty, answer 10 questions with 15 seconds each,
build streaks and compare scores on a global Firestore scoreboard.
Questions come from [Open Trivia DB](https://opentdb.com/).

**Stack:** Flutter · Riverpod · `http` · Firebase Auth + Cloud Firestore · `shared_preferences`

## Status

- [x] Stage 1C — feature-first folders, dependencies, Riverpod set-up, [data-model diagram](docs/data_model.md)
- [ ] Stage 2A — screens, router, theme, reusable widgets
- [ ] Stage 2B — models, quiz controller, scoring
- [ ] Stage 2C — Open Trivia DB client, Firebase Auth, Firestore scoreboard

## Getting started

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable) and an Android emulator or device.
2. `flutter pub get`
3. `flutter run`

Firebase is not connected yet. From stage 2C on, run `flutterfire configure` once to generate the Firebase config files.

## Project structure

```
lib/
  app/        theme, router, constants
  core/       errors, utils, shared widgets
  features/   categories · quiz · results · scoreboard · auth
              each split into data/ (API, DTOs) · domain/ (models, rules) · presentation/ (screens, providers)
test/         mirrors lib/
docs/         design documents
```

## Commands

| Task | Command |
|---|---|
| Run | `flutter run` |
| Analyze | `flutter analyze` |
| Test | `flutter test` |
| Release APK | `flutter build apk --release` |

## Release build

`flutter build apk --release` writes `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the debug key, which is fine for coursework but not for the Play Store.
