# QuizRush

A Flutter timed-trivia app. Pick a category and a difficulty, answer 10 questions with 15 seconds each,
build streaks for bonus points and compare your score on a scoreboard.
Questions come from the free [Open Trivia DB](https://opentdb.com/) web API.

**Stack:** Flutter (Dart) · Riverpod (state management) · `http` (REST API) · Firebase Auth + Cloud Firestore · `shared_preferences` (local storage)

## Features

- Login as a guest (anonymous) or with email and password; sign out from Home.
- Browse the Open Trivia DB categories and choose Easy, Medium or Hard.
- 10 questions per round, 15 seconds each. A timeout counts as a wrong answer.
- Score = 10 per correct answer + the seconds left; x1.5 from the 3rd correct answer in a row.
- The correct answer is shown for 1 second after each choice, then the next question slides in.
- Best score per category and difficulty is stored on the phone (works offline).
- Scoreboard (top 20, category filter, your row marked "(you)").
- Animations: timer ring, answer colour fade and shake, progress bar, question slide, Hero flights: score chip (Quiz→Results) and logo (Home→Categories),
  score count-up, confetti, staggered scoreboard rows. All have a reduced-motion fallback.
- Accessibility: screen-reader labels, colour contrast checked by tests, tap targets of at least 48 px.
- Friendly error messages with a Retry button (offline, rate limit, no questions, scoreboard down).

> **Firebase is connected.** The app uses the Firebase project `quiz-rush-290fc`: Firebase Auth (anonymous and
> email/password) and a shared Cloud Firestore scoreboard (`FirebaseAuthRepository`, `FirestoreScoreboardRepository`,
> chosen in `lib/app/providers.dart`; `main.dart` calls `Firebase.initializeApp`). The generated files
> `lib/firebase_options.dart` and `android/app/google-services.json` hold Firebase client identifiers, which are meant to ship
> inside the app; they are not secrets, because access is controlled by `firestore.rules` and Firebase Auth.
> The automated tests still use the in-memory fakes (`InMemoryAuthRepository`, `InMemoryScoreboardRepository`), so they
> need no network. All 19 manual checks passed on a Samsung Galaxy A24 (SM-A245F, Android 16) with the release APK on 2026-12-07 (see `docs/test_report.md`, section 6).

## Screenshots

Taken on an Android phone with the app connected to Firebase.

### Login

Play as a guest or sign in / create an account with email and password.

<img src="docs/screenshots/01_login.jpeg" alt="Login screen" width="260">

### Home

Greeting with your player name, your best score, the Play and Scoreboard buttons, and Sign out (top right).

<img src="docs/screenshots/02_home.jpeg" alt="Home screen" width="260">

### Categories

Choose Easy, Medium or Hard, then tap an Open Trivia DB category to start a round.

<img src="docs/screenshots/03_categorie.jpeg" alt="Categories screen" width="260">

### Quiz

A question with the 15-second timer ring, the progress bar and the score chip.

<img src="docs/screenshots/04_quiz.jpeg" alt="Quiz screen" width="260">

### Correct answer

The chosen answer turns green and the points for that question are shown for 1 second.

<img src="docs/screenshots/05_correct_answer.jpeg" alt="Correct answer screen" width="260">

### Wrong answer

The wrong choice turns red (with a short shake) and the correct answer is shown in green.

<img src="docs/screenshots/06_wrong_answer.jpeg" alt="Wrong answer screen" width="260">

### Results

Final score (counted up), accuracy and best streak, with Play again, Scoreboard and Home.

<img src="docs/screenshots/07_results.jpeg" alt="Results screen" width="260">

### Scoreboard

Top scores from Firebase Firestore with medals for the top 3 and a category filter.

<img src="docs/screenshots/08_scoreboard.jpeg" alt="Scoreboard screen" width="260">

### Dark mode

The app follows the phone's dark mode setting (Login screen shown).

<img src="docs/screenshots/09_dark_mode.jpeg" alt="Dark mode screen" width="260">

## Setup

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable) and an Android emulator or phone.
   This project was built with Flutter 3.50.2 / Dart 3.14.
2. In the project folder run `flutter pub get` to download the packages.
3. `flutter run` starts the app. It talks to the Firebase project above, so the phone needs internet for sign-in and the scoreboard.

### Firebase setup (done for this project)

These steps needed the owner's Google account. They are listed so you can repeat them with your own Firebase project.
All 8 steps are done for `quiz-rush-290fc`; the rules and index were deployed on 2026-12-07. Re-run step 8 after changing `firestore.rules` or `firestore.indexes.json`.

1. Install the Firebase CLI (needs Node.js): `npm install -g firebase-tools`
2. Log in: `firebase login`
3. In the [Firebase console](https://console.firebase.google.com/) create a project.
4. In the console open Authentication > Sign-in method and enable **Anonymous** and **Email/Password**.
5. In the console create a **Firestore** database (production mode).
6. Install the FlutterFire tool: `dart pub global activate flutterfire_cli`
7. Connect the app: `flutterfire configure --project=<your-project-id> --platforms=android,web`
   (this generates the Firebase config files; they are not stored by hand and contain no secrets you typed).
8. Publish the security rules and the index from this repo:
   `firebase deploy --only firestore:rules,firestore:indexes`
   (files: `firestore.rules`, `firestore.indexes.json`)

## Commands

| Task | Command |
|---|---|
| Install packages | `flutter pub get` |
| Run | `flutter run` |
| Analyze (must say "No issues found!") | `flutter analyze` |
| Test (194 tests) | `flutter test` |
| Test with coverage | `flutter test --coverage` |
| Release APK | `flutter build apk --release` |

If Flutter is not on your PATH (Windows PowerShell): `$env:Path = "C:\Users\hahar\flutter\bin;$env:Path"`

## Release build

`flutter build apk --release` writes `build/app/outputs/flutter-apk/app-release.apk` (about 51 MB).
It is signed with the **debug key** (`android/app/build.gradle.kts`), which is fine for coursework and
installing on a phone, but not accepted by the Play Store.

## Project structure

```
lib/
  main.dart     starts the app: loads SharedPreferences, creates the Riverpod ProviderScope
  app/          theme, router (named routes), constants, providers.dart (shared objects), AuthGate
  core/         errors (Result, Failure), network (throttle, JSON helper), html decode, shared widgets
  features/     categories · quiz · results · scoreboard · auth · home
                each split into data/ (API, Firebase, DTOs) · domain/ (models, rules) · presentation/ (screens, providers)
test/           mirrors lib/ (194 tests, 98.6 % line coverage of the files the tests load)
docs/           documents (see below)
firestore.rules, firestore.indexes.json   Firestore security rules and index
```

## Documentation

| Document | What is in it |
|---|---|
| [docs/design.md](docs/design.md) | Stage 1B: navigation, wireframes, animations, colours |
| [docs/data_model.md](docs/data_model.md) | The core models and the Firestore data |
| [docs/architecture.md](docs/architecture.md) | Layer diagram, provider graph, sequence diagram of one answer |
| [docs/user_guide.md](docs/user_guide.md) | How to play, scoring example, every error message |
| [docs/test_report.md](docs/test_report.md) | Test numbers, coverage, manual test checklist |
| [docs/bug_list.md](docs/bug_list.md) | Bugs found and fixed, open limitations |
| [docs/demo_script.md](docs/demo_script.md) | Timed 2-minute demo script |
| [docs/presentation_outline.md](docs/presentation_outline.md) | About 10 slides with speaker notes |
| [docs/viva_guide.md](docs/viva_guide.md) | Plain explanation of every part and 20 examiner questions |
| [docs/plan.md](docs/plan.md) | The build plan |

## Status

- [x] Stage 1A — project proposal
- [x] Stage 1B — design document ([design.md](docs/design.md))
- [x] Stage 1C — feature-first folders, dependencies, Riverpod set-up, data model
- [x] Stage 2A — screens, router, theme, reusable widgets
- [x] Stage 2B — models, quiz controller, scoring
- [x] Stage 2C — Open Trivia DB client, auth and scoreboard repositories (Firebase classes written)
- [x] Stage 3A — test report and bug list
- [x] Stage 3B — accessibility pass, app icon, splash, release APK
- [x] Stage 3C — README, architecture, user guide, demo script, presentation, viva guide
